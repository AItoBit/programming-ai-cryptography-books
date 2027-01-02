package main

import (
	"context"
	"database/sql"
	"encoding/csv"
	"fmt"
	"io"
	"net/http"
	"net/http/httptest"
	"os"
	"strconv"
	"time"

	"github.com/mattn/go-sqlite3"
	"go.opentelemetry.io/otel/attribute"
	"go.opentelemetry.io/otel/propagation"
	sdktrace "go.opentelemetry.io/otel/sdk/trace"
	"go.opentelemetry.io/otel/sdk/trace/tracetest"
	"go.opentelemetry.io/otel/trace"
)

const pause = 30 * time.Millisecond

type result struct {
	id   string
	body string
	err  error
}

func must(ok bool, message string) {
	if !ok {
		panic(message)
	}
}

func server(tracer trace.Tracer, name string, handler http.HandlerFunc) *httptest.Server {
	return httptest.NewServer(http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
		ctx := (propagation.TraceContext{}).Extract(r.Context(), propagation.HeaderCarrier(r.Header))
		ctx, span := tracer.Start(ctx, name, trace.WithSpanKind(trace.SpanKindServer),
			trace.WithAttributes(attribute.String("lab.request", r.URL.Query().Get("id"))))
		defer span.End()
		handler(w, r.WithContext(ctx))
	}))
}

func call(client *http.Client, ctx context.Context, url, id string) (string, error) {
	req, err := http.NewRequestWithContext(ctx, http.MethodGet, url+"?id="+id, nil)
	if err != nil {
		return "", err
	}
	(propagation.TraceContext{}).Inject(ctx, propagation.HeaderCarrier(req.Header))
	response, err := client.Do(req)
	if err != nil {
		return "", err
	}
	defer response.Body.Close()
	if response.StatusCode != http.StatusOK {
		return "", fmt.Errorf("HTTP %d", response.StatusCode)
	}
	data, err := io.ReadAll(response.Body)
	return string(data), err
}

func relay(client *http.Client, target string) http.HandlerFunc {
	return func(w http.ResponseWriter, r *http.Request) {
		body, err := call(client, r.Context(), target, r.URL.Query().Get("id"))
		if err != nil {
			http.Error(w, err.Error(), http.StatusBadGateway)
			return
		}
		fmt.Fprint(w, body)
	}
}

func fixture(path string) (*sql.DB, chan struct{}, chan struct{}) {
	entered, queued := make(chan struct{}), make(chan struct{})
	sql.Register("trace-lab-sqlite", &sqlite3.SQLiteDriver{ConnectHook: func(c *sqlite3.SQLiteConn) error {
		return c.RegisterFunc("lab_pause", func(delay int64) int64 {
			if delay != 0 {
				close(entered)
				<-queued
				time.Sleep(time.Duration(delay) * time.Millisecond)
			}
			return 0
		}, false)
	}})
	db, err := sql.Open("trace-lab-sqlite", ":memory:")
	must(err == nil, fmt.Sprint(err))
	db.SetMaxOpenConns(1)
	schema, err := os.ReadFile(path)
	must(err == nil, fmt.Sprint(err))
	_, err = db.Exec(string(schema))
	must(err == nil, fmt.Sprint(err))
	return db, entered, queued
}

func database(tracer trace.Tracer, db *sql.DB, queued chan struct{}) http.HandlerFunc {
	sem := make(chan struct{}, 1)
	return func(w http.ResponseWriter, r *http.Request) {
		id := r.URL.Query().Get("id")
		attrs := trace.WithAttributes(attribute.String("lab.request", id))
		_, wait := tracer.Start(r.Context(), "db.queue", attrs)
		if id == "fast" {
			close(queued)
		}
		sem <- struct{}{}
		wait.End()
		defer func() { <-sem }()
		ctx, execution := tracer.Start(r.Context(), "db.execute", attrs)
		var price, delay int64
		if id == "slow" {
			delay = pause.Milliseconds()
		}
		err := db.QueryRowContext(ctx, "SELECT price + lab_pause(?) FROM inventory WHERE id=1", delay).Scan(&price)
		execution.End()
		if err != nil {
			http.Error(w, err.Error(), http.StatusInternalServerError)
			return
		}
		fmt.Fprint(w, price)
	}
}

func record(path string, spans tracetest.SpanStubs) {
	file, err := os.Create(path)
	must(err == nil, fmt.Sprint(err))
	defer file.Close()
	out := csv.NewWriter(file)
	must(out.Write([]string{"id", "span", "trace_id", "span_id", "parent_id", "start_ns", "end_ns", "duration_ns"}) == nil, "header")
	byID := map[string]map[string]tracetest.SpanStub{}
	for _, span := range spans {
		var id string
		for _, a := range span.Attributes {
			if a.Key == "lab.request" {
				id = a.Value.AsString()
			}
		}
		if byID[id] == nil {
			byID[id] = map[string]tracetest.SpanStub{}
		}
		must(byID[id][span.Name].Name == "", "duplicate span")
		byID[id][span.Name] = span
		row := []string{id, span.Name, span.SpanContext.TraceID().String(),
			span.SpanContext.SpanID().String(), span.Parent.SpanID().String(),
			strconv.FormatInt(span.StartTime.UnixNano(), 10), strconv.FormatInt(span.EndTime.UnixNano(), 10),
			strconv.FormatInt(span.EndTime.Sub(span.StartTime).Nanoseconds(), 10)}
		must(out.Write(row) == nil, "write span")
	}
	out.Flush()
	must(out.Error() == nil && len(spans) == 10 && len(byID) == 2, "complete span table")
	for _, id := range []string{"slow", "fast"} {
		req := byID[id]
		root := req["gateway"]
		must(root.SpanContext.IsValid() && !root.Parent.IsValid(), id+" invalid root")
		for child, parent := range map[string]string{"worker": "gateway", "storage": "worker", "db.queue": "storage", "db.execute": "storage"} {
			a, b := req[child], req[parent]
			must(a.SpanContext.TraceID() == root.SpanContext.TraceID(), id+" trace continuity")
			must(a.Parent.SpanID() == b.SpanContext.SpanID(), id+" parent edge")
			if child == "worker" || child == "storage" {
				must(a.Parent.IsRemote(), id+" W3C extraction")
			}
		}
		q, x := req["db.queue"], req["db.execute"]
		must(!x.StartTime.Before(q.EndTime), "same-request phases overlap")
		fmt.Printf("%s: queue=%d us execute=%d us\n", id, q.EndTime.Sub(q.StartTime).Microseconds(), x.EndTime.Sub(x.StartTime).Microseconds())
	}
	must(byID["slow"]["gateway"].SpanContext.TraceID() != byID["fast"]["gateway"].SpanContext.TraceID(), "distinct roots")
	slow, fast := byID["slow"]["db.execute"], byID["fast"]["db.queue"]
	must(slow.EndTime.Sub(slow.StartTime) >= pause, "configured SQL stall did not run")
	must(fast.EndTime.Sub(fast.StartTime) >= pause/2, "second request did not visibly queue")
	must(!byID["fast"]["db.execute"].StartTime.Before(slow.EndTime), "serialized SQL overlapped")
}

func main() {
	must(len(os.Args) == 3, "usage: trace-lab schema.sql spans.csv")
	db, entered, queued := fixture(os.Args[1])
	defer db.Close()
	var version string
	must(db.QueryRow("SELECT sqlite_version()").Scan(&version) == nil, "SQLite version")
	fmt.Println("SQLite", version)
	exporter := tracetest.NewInMemoryExporter()
	tp := sdktrace.NewTracerProvider(sdktrace.WithSyncer(exporter))
	defer tp.Shutdown(context.Background())
	tracer := tp.Tracer("trace-lab")
	client := &http.Client{Timeout: 8 * time.Second}
	store := server(tracer, "storage", database(tracer, db, queued))
	defer store.Close()
	worker := server(tracer, "worker", relay(client, store.URL))
	defer worker.Close()
	gateway := server(tracer, "gateway", relay(client, worker.URL))
	defer gateway.Close()
	finished := make(chan result, 2)
	issue := func(id string) {
		body, err := call(client, context.Background(), gateway.URL, id)
		finished <- result{id, body, err}
	}
	go issue("slow")
	select {
	case <-entered:
	case <-time.After(5 * time.Second):
		panic("slow SQL never started")
	}
	go issue("fast")
	for i := 0; i < 2; i++ {
		got := <-finished
		must(got.err == nil && got.body == "7", fmt.Sprintf("bad %s response: %+v", got.id, got))
	}
	record(os.Args[2], exporter.GetSpans())
	fmt.Println("2 requests, 10 spans, 8 checked parent edges, 2 equal SQL results")
}

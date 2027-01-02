package main

import (
	"context"
	"encoding/csv"
	"os"
	"reflect"
	"strconv"
	"sync"
	"testing"
)

func policyForTest(t *testing.T) Policy {
	t.Helper()
	binary := os.Getenv("OPA_BINARY")
	if binary == "" {
		t.Fatal("OPA_BINARY must name the pinned executable")
	}
	return Policy{binary, "../policy/documents.rego"}
}

func TestDecisionMatrix(t *testing.T) {
	policy := policyForTest(t)
	input, err := os.Open("../data/decisions.csv")
	if err != nil {
		t.Fatal(err)
	}
	defer input.Close()
	records, err := csv.NewReader(input).ReadAll()
	if err != nil || len(records) != 31 {
		t.Fatalf("fixture length=%d, err=%v", len(records), err)
	}
	denials := 0
	for _, row := range records[1:] {
		pub, err := strconv.ParseBool(row[2])
		if err != nil {
			t.Fatal(err)
		}
		want, err := strconv.ParseBool(row[4])
		if err != nil {
			t.Fatal(err)
		}
		before := map[string]Document{
			"d":         {Metadata{"alice", pub}, "synthetic private body"},
			"unrelated": {Metadata{"carol", false}, "unrelated body"},
		}
		service := NewService(before, policy)
		resp := service.Handle(context.Background(), Actor{row[1], row[0]},
			Request{"d", row[3], "new body"})
		after := service.Snapshot()
		if resp.Allowed != want {
			t.Fatalf("matrix row %v: reply=%+v", row, resp)
		}
		if !want {
			denials++
			if resp != (Reply{}) || !reflect.DeepEqual(after, before) {
				t.Fatalf("denial exposed content or changed the store: %v", row[:4])
			}
			continue
		}
		switch row[3] {
		case "read":
			if resp.Body != before["d"].Body || !reflect.DeepEqual(after, before) {
				t.Fatal("authorized read changed the store or returned the wrong body")
			}
		case "update":
			if after["d"] != (Document{before["d"].Metadata, "new body"}) ||
				after["unrelated"] != before["unrelated"] || len(after) != 2 {
				t.Fatal("update changed metadata or another document")
			}
		case "delete":
			if len(after) != 1 || after["unrelated"] != before["unrelated"] {
				t.Fatal("delete did not remove exactly the requested document")
			}
		}
	}
	t.Logf("Verified %d matrix decisions, including %d rejected requests.", len(records)-1, denials)
}

func TestRejectsPolicyErrorsAndMissingRecords(t *testing.T) {
	actual := policyForTest(t)
	before := map[string]Document{"d": {Metadata{"alice", false}, "old body"}}
	for _, policy := range []Policy{{"/nonexistent/local-opa", actual.Path},
		{actual.Binary, "../policy/missing.rego"}, {"/bin/echo", actual.Path}} {
		service := NewService(before, policy)
		reply := service.Handle(context.Background(), Actor{"alice", "admin"}, Request{"d", "delete", ""})
		if reply != (Reply{}) || !reflect.DeepEqual(service.Snapshot(), before) {
			t.Fatal("policy failure changed the store")
		}
	}
	service := NewService(before, actual)
	for _, request := range []Request{{"missing", "read", ""}, {"d", "copy", ""}, {"d", "update", string(make([]byte, 1025))}} {
		reply := service.Handle(context.Background(), Actor{"admin-id", "admin"}, request)
		if reply != (Reply{}) || !reflect.DeepEqual(service.Snapshot(), before) {
			t.Fatal("invalid request changed the store")
		}
	}
}

func TestLocalEnvelope(t *testing.T) {
	if _, ok := decode("{\"id\":\"d\",\"action\":\"read\",\"actor\":\"admin\"}"); ok {
		t.Fatal("decoded a request that tried to supply its own actor")
	}
	if _, ok := decode("{\"id\":\"d\",\"action\":\"read\"} {}"); ok {
		t.Fatal("decoded multiple envelopes as one request")
	}
}

func TestConcurrentDenials(t *testing.T) {
	service := NewService(map[string]Document{"d": {Metadata{"alice", false}, "initial"}}, policyForTest(t))
	var group sync.WaitGroup
	for i := 0; i < 6; i++ {
		group.Add(1)
		go func() {
			defer group.Done()
			if service.Handle(context.Background(), Actor{"bob", "editor"}, Request{"d", "update", "unused"}).Allowed {
				t.Error("unauthorized concurrent update")
			}
		}()
	}
	group.Add(1)
	go func() {
		defer group.Done()
		if !service.Handle(context.Background(), Actor{"alice", "editor"}, Request{"d", "update", "approved"}).Allowed {
			t.Error("authorized concurrent update failed")
		}
	}()
	group.Wait()
	if service.Snapshot()["d"].Body != "approved" {
		t.Fatal("denial overwrote authorized body")
	}
}

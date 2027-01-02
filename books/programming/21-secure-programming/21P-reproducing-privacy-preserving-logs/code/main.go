package main

import (
	"bufio"
	"log/slog"
	"os"
	"regexp"
	"strings"
)

var id = regexp.MustCompile("^case-[0-9]{2}$")
var trace = regexp.MustCompile("^trace-[0-9]{3}$")

func oneOf(s string, allowed ...string) bool {
	for _, value := range allowed {
		if s == value {
			return true
		}
	}
	return false
}

func main() {
	if len(os.Args) != 3 || !oneOf(os.Args[1], "minimal", "review") {
		os.Exit(2)
	}
	file, err := os.Open(os.Args[2])
	if err != nil {
		os.Exit(2)
	}
	defer file.Close()
	scan := bufio.NewScanner(file)
	scan.Buffer(make([]byte, 0, 4096), 4096)
	if !scan.Scan() || !strings.HasPrefix(scan.Text(), "id\t") {
		os.Exit(2)
	}
	logger := slog.New(slog.NewJSONHandler(os.Stdout, nil))
	for scan.Scan() {
		f := strings.Split(scan.Text(), "\t")
		if len(f) != 6 || !id.MatchString(f[0]) || !oneOf(f[1], "start", "validate", "throttle") {
			os.Exit(2)
		}
		attrs := []any{"case", f[0], "event", f[1]}
		if os.Args[1] == "review" {
			if oneOf(f[2], "retry", "invalid", "limit") {
				attrs = append(attrs, "diagnostic", f[2])
			}
			if trace.MatchString(f[3]) {
				attrs = append(attrs, "correlation", f[3])
			}
		}
		logger.Info("redacted", attrs...)
	}
	if scan.Err() != nil {
		os.Exit(2)
	}
}

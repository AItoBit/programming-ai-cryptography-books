package main

import (
	"bufio"
	"context"
	"encoding/json"
	"flag"
	"fmt"
	"io"
	"os"
	"strings"
)

func decode(line string) (r Request, ok bool) {
	decoder := json.NewDecoder(strings.NewReader(line))
	decoder.DisallowUnknownFields()
	if err := decoder.Decode(&r); err != nil {
		return Request{}, false
	}
	var unexpected any
	if decoder.Decode(&unexpected) != io.EOF || r.ID == "" || r.Action == "" {
		return Request{}, false
	}
	return r, true
}

func main() {
	actorID := flag.String("actor", "", "session identity from the local operator")
	role := flag.String("role", "", "session role from the local operator")
	opa := flag.String("opa", "opa", "path to OPA executable")
	policy := flag.String("policy", "../policy/documents.rego", "policy file")
	flag.Parse()
	service := NewService(map[string]Document{
		"public":  {Metadata{"alice", true}, "public body"},
		"private": {Metadata{"alice", false}, "private body"},
	}, Policy{*opa, *policy})
	actor := Actor{*actorID, *role}
	scan := bufio.NewScanner(os.Stdin)
	scan.Buffer(make([]byte, 0, 4096), 4096)
	out := json.NewEncoder(os.Stdout)
	for scan.Scan() {
		reply := Reply{}
		if request, ok := decode(scan.Text()); ok {
			reply = service.Handle(context.Background(), actor, request)
		}
		if err := out.Encode(reply); err != nil {
			fmt.Fprintln(os.Stderr, "response write failed")
			os.Exit(1)
		}
	}
	if scan.Err() != nil {
		fmt.Fprintln(os.Stderr, "input rejected")
		os.Exit(2)
	}
}

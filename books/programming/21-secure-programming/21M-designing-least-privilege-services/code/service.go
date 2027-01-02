package main

import (
	"bytes"
	"context"
	"encoding/json"
	"errors"
	"os/exec"
	"sync"
	"time"
)

type Actor struct {
	ID   string `json:"id"`
	Role string `json:"role"`
}

type Metadata struct {
	Owner  string `json:"owner"`
	Public bool   `json:"public"`
}

type Document struct {
	Metadata
	Body string
}

type Request struct {
	ID     string `json:"id"`
	Action string `json:"action"`
	Body   string `json:"body,omitempty"`
}

type Reply struct {
	Allowed bool   `json:"allowed"`
	Body    string `json:"body,omitempty"`
}

type PolicyInput struct {
	Actor    Actor    `json:"actor"`
	Document Metadata `json:"document"`
	Action   string   `json:"action"`
}

type Policy struct {
	Binary string
	Path   string
}

func (p Policy) Decide(ctx context.Context, input PolicyInput) (bool, error) {
	data, err := json.Marshal(input)
	if err != nil {
		return false, err
	}
	ctx, cancel := context.WithTimeout(ctx, 2*time.Second)
	defer cancel()
	cmd := exec.CommandContext(ctx, p.Binary, "eval", "--strict-builtin-errors", "--format=json",
		"--data", p.Path, "--stdin-input", "data.documents.allow")
	cmd.Stdin = bytes.NewReader(data)
	out, err := cmd.Output()
	if err != nil {
		return false, errors.New("policy execution failed")
	}
	var result struct {
		Result []struct {
			Expressions []struct {
				Value *bool `json:"value"`
			} `json:"expressions"`
		} `json:"result"`
	}
	if err := json.Unmarshal(out, &result); err != nil || len(result.Result) != 1 ||
		len(result.Result[0].Expressions) != 1 || result.Result[0].Expressions[0].Value == nil {
		return false, errors.New("invalid policy response")
	}
	return *result.Result[0].Expressions[0].Value, nil
}

type Service struct {
	mu     sync.Mutex
	store  map[string]Document
	policy Policy
}

func NewService(initial map[string]Document, policy Policy) *Service {
	return &Service{store: clone(initial), policy: policy}
}

func clone(source map[string]Document) map[string]Document {
	result := make(map[string]Document, len(source))
	for id, doc := range source {
		result[id] = doc
	}
	return result
}

func (s *Service) Snapshot() map[string]Document {
	s.mu.Lock()
	defer s.mu.Unlock()
	return clone(s.store)
}

func (s *Service) Handle(ctx context.Context, actor Actor, request Request) Reply {
	s.mu.Lock()
	defer s.mu.Unlock()
	current, exists := s.store[request.ID]
	if !exists || len(request.Body) > 1024 {
		return Reply{}
	}
	allowed, err := s.policy.Decide(ctx, PolicyInput{actor, current.Metadata, request.Action})
	if err != nil || !allowed || ctx.Err() != nil {
		return Reply{}
	}
	switch request.Action {
	case "read":
		return Reply{Allowed: true, Body: current.Body}
	case "update":
		current.Body = request.Body
		s.store[request.ID] = current
	case "delete":
		delete(s.store, request.ID)
	default:
		return Reply{}
	}
	return Reply{Allowed: true}
}

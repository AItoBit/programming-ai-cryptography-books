package main

import (
    "testing"
    "example.test/used"
    "example.test/gen"
)

func TestNames(t *testing.T) {
    if used.Name != "used" || gen.Name != "gen" {
        t.Fatal("unexpected vendored library")
    }
}

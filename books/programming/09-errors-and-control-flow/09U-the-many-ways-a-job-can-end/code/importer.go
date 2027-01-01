package main

import (
	"bufio"
	"context"
	"fmt"
	"os"
	"os/signal"
	"path/filepath"
	"strconv"
)

var phases = []string{"entry", "input", "staged", "write", "sealed", "rename"}

func importFile(ctx context.Context, from, to string, notify func(string)) error {
	poll := func(phase string) error {
		notify(phase)
		if err := ctx.Err(); err != nil {
			return fmt.Errorf("%s: %w", phase, err)
		}
		return nil
	}
	if err := poll("entry"); err != nil {
		return err
	}
	if filepath.Clean(from) == filepath.Clean(to) {
		return fmt.Errorf("input and output paths must differ")
	}
	src, err := os.Open(from)
	if err != nil {
		return fmt.Errorf("input: %w", err)
	}
	defer src.Close()
	info, err := src.Stat()
	if err != nil {
		return fmt.Errorf("input metadata: %w", err)
	}
	if !info.Mode().IsRegular() || info.Size() > 1<<20 {
		return fmt.Errorf("input must be a regular file no larger than 1 MiB")
	}
	if err := poll("input"); err != nil {
		return err
	}
	dst, err := os.CreateTemp(filepath.Dir(to), ".import-")
	if err != nil {
		return fmt.Errorf("staged: %w", err)
	}
	stage := dst.Name()
	defer os.Remove(stage)
	defer dst.Close()
	if err := poll("staged"); err != nil {
		return err
	}

	rows := bufio.NewScanner(src)
	rows.Buffer(make([]byte, 4096), 1<<20)
	for lineNo := 1; rows.Scan(); lineNo++ {
		record := rows.Text()
		value, parseErr := strconv.Atoi(record)
		valid := len(record) >= 1 && len(record) <= 6 && parseErr == nil
		for _, char := range record {
			valid = valid && char >= '0' && char <= '9'
		}
		if !valid {
			return fmt.Errorf("line %d: expected 1 to 6 ASCII digits", lineNo)
		}
		if _, err := fmt.Fprintln(dst, 2*value); err != nil {
			return fmt.Errorf("write: %w", err)
		}
		if err := poll("write"); err != nil {
			return err
		}
	}
	if err := rows.Err(); err != nil {
		return fmt.Errorf("read: %w", err)
	}
	if err := dst.Close(); err != nil {
		return fmt.Errorf("close output: %w", err)
	}
	if err := src.Close(); err != nil {
		return fmt.Errorf("close input: %w", err)
	}
	if err := poll("sealed"); err != nil {
		return err
	}
	if err := poll("rename"); err != nil {
		return err
	}
	if err := os.Rename(stage, to); err != nil {
		return fmt.Errorf("rename: %w", err)
	}
	return nil
}

func main() {
	if len(os.Args) < 3 || len(os.Args) > 4 {
		fmt.Fprintln(os.Stderr, "usage: importer INPUT OUTPUT [cancellation-phase]")
		os.Exit(2)
	}
	ctx, stop := signal.NotifyContext(context.Background(), os.Interrupt)
	defer stop()
	ctx, cancel := context.WithCancel(ctx)
	defer cancel()
	point := ""
	if len(os.Args) == 4 {
		point = os.Args[3]
		valid := false
		for _, phase := range phases {
			valid = valid || point == phase
		}
		if !valid {
			fmt.Fprintln(os.Stderr, "unknown cancellation phase")
			os.Exit(2)
		}
	}
	err := importFile(ctx, os.Args[1], os.Args[2], func(phase string) {
		if phase == point {
			cancel()
		}
	})
	if err != nil {
		fmt.Fprintln(os.Stderr, err)
		os.Exit(1)
	}
}

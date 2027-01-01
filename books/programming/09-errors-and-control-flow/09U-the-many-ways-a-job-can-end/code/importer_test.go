package main

import (
	"context"
	"errors"
	"os"
	"path/filepath"
	"strings"
	"testing"
)

func verify(t *testing.T, path, output string) {
	t.Helper()
	dir := filepath.Dir(path)
	want := filepath.Join(dir,"out.txt")
	if data,err := os.ReadFile(want); err!=nil || string(data)!=output {
		t.Fatalf("output: %q (%v)",data,err)
	}
	entries,err:=os.ReadDir(dir)
	if err!=nil || len(entries)!=2 { t.Fatalf("residue in directory: %v, %v",entries,err) }
	fds,err:=os.ReadDir("/proc/self/fd")
	if err!=nil { t.Fatal(err) }
	for _,fd:=range fds {
		link,_:=os.Readlink(filepath.Join("/proc/self/fd",fd.Name()))
		if strings.HasPrefix(link,dir+"/") { t.Fatalf("live file handle: %s",link) }
	}
}

func exercise(t *testing.T, input, cancelAt, expected string) error {
	t.Helper()
	dir:=t.TempDir()
	from,to:=filepath.Join(dir,"in.txt"),filepath.Join(dir,"out.txt")
	if err:=os.WriteFile(from,[]byte(input),0600);err!=nil { t.Fatal(err) }
	if err:=os.WriteFile(to,[]byte("old\n"),0600);err!=nil { t.Fatal(err) }
	ctx, cancel:=context.WithCancel(context.Background())
	defer cancel()
	err:=importFile(ctx,from,to,func(phase string){ if phase==cancelAt { cancel() } })
	verify(t,from,expected)
	if after,rerr:=os.ReadFile(from);rerr!=nil||string(after)!=input { t.Fatalf("input changed: %q %v", after,rerr) }
	return err
}

func TestImports(t *testing.T) {
	for _,phase:=range phases {
		err:=exercise(t,"7\r\n03\n999999",phase,"old\n")
		if !errors.Is(err,context.Canceled)||!strings.HasPrefix(err.Error(),phase+":") { t.Fatalf("%s: %v",phase,err) }
	}
	const good="7\r\n03\n999999"
	if err:=exercise(t,good,"","14\n6\n1999998\n");err!=nil { t.Fatal(err) }
	if err:=exercise(t,"","","");err!=nil { t.Fatal(err) }
	for _,bad:=range []string{"1\n+7\n","1\n7\r8\n","1\n1234567\n","1\n\n"} {
		err:=exercise(t,bad,"","old\n")
		if err==nil||err.Error()!="line 2: expected 1 to 6 ASCII digits" { t.Fatalf("wrong validation error: %v",err) }
	}
	t.Log("12 cases; destination, directory residue, input and /proc/self/fd verified")
}

package main

import (
	"bufio"
	"encoding/csv"
	"errors"
	"fmt"
	"image"
	_ "image/jpeg"
	_ "image/png"
	"io"
	"os"
	"strconv"
	"sync"
)

type job struct {
	id int
	path string
}
type result struct {
	job job
	format string
	width,height int
	status string
}

func inspect(item job) result {
	out:=result{job:item,status:"missing"}
	file,err:=os.Open(item.path)
	if err!=nil {
		if !errors.Is(err,os.ErrNotExist) { out.status="open_error" }
		return out
	}
	defer file.Close()
	cfg,format,err:=image.DecodeConfig(file)
	out.status="invalid"
	if err==nil && cfg.Width>0 && cfg.Height>0 {
		out.status,out.format,out.width,out.height="ok",format,cfg.Width,cfg.Height
	}
	return out
}

func pipeline(paths []string, workers int, output io.Writer) error {
	work:=make(chan job,2*workers)
	done:=make(chan result,2*workers)
	go func(){
		defer close(work)
		for id,path:=range paths { work<-job{id,path} }
	}()
	var group sync.WaitGroup
	group.Add(workers)
	for i:=0;i<workers;i++ {
		go func(){
			defer group.Done()
			for task:=range work { done<-inspect(task) }
		}()
	}
	go func(){ group.Wait(); close(done) }()
	rows:=make([]result,len(paths))
	seen:=make([]bool,len(paths))
	bad:=false
	count:=0
	for row:=range done {
		id:=row.job.id
		if id<0 || id>=len(seen) || seen[id] {
			bad=true
			continue
		}
		seen[id]=true
		rows[id]=row
		count++
	}
	if bad || count!=len(paths) { return fmt.Errorf("result identity mismatch") }
	writer:=csv.NewWriter(output)
	if err:=writer.Write([]string{"id","path","format","width","height","status"});err!=nil { return err }
	for _,row:=range rows {
		if err:=writer.Write([]string{strconv.Itoa(row.job.id),row.job.path,row.format,
			strconv.Itoa(row.width),strconv.Itoa(row.height),row.status});err!=nil { return err }
	}
	writer.Flush()
	return writer.Error()
}

func run(args []string) error {
	if len(args)!=2 { return fmt.Errorf("usage: metadata WORKERS MANIFEST") }
	workers,err:=strconv.Atoi(args[0])
	if err!=nil || workers<1 || workers>64 { return fmt.Errorf("workers must be 1 to 64") }
	manifest,err:=os.Open(args[1])
	if err!=nil { return err }
	defer manifest.Close()
	var paths []string
	scanner:=bufio.NewScanner(manifest)
	for scanner.Scan() {
		if scanner.Text()=="" { return fmt.Errorf("empty manifest row") }
		paths=append(paths,scanner.Text())
	}
	if err:=scanner.Err();err!=nil { return err }
	return pipeline(paths,workers,os.Stdout)
}
func main(){
	if err:=run(os.Args[1:]);err!=nil {
		fmt.Fprintln(os.Stderr,err)
		os.Exit(1)
	}
}

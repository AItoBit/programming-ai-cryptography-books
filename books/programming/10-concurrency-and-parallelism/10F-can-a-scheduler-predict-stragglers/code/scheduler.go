package main

import (
	"encoding/csv"
	"fmt"
	"os"
	"sort"
	"strconv"
)

const workers = 4
const ageLimit = 24

type job struct {
	id, release, home, cost int
	class string
}
type pair struct { sum, count int }

func load(path string) (map[string][]job,error) {
	file, err := os.Open(path)
	if err != nil { return nil,err }
	defer file.Close()
	rows,err:=csv.NewReader(file).ReadAll()
	if err!=nil || len(rows)<2 { return nil,fmt.Errorf("invalid workload CSV") }
	expected:=[]string{"scenario","id","release","home","class","cost"}
	for i,s:=range expected {if i>=len(rows[0])||rows[0][i]!=s {return nil,fmt.Errorf("invalid header")}}
	if len(rows[0])!=len(expected) {return nil,fmt.Errorf("invalid header length")}
	data:=map[string][]job{}
	seen:=map[int]bool{}
	for _,row:=range rows[1:] {
		var values [4]int
		for i,k:=range []int{1,2,3,5} {
			v,e:=strconv.Atoi(row[k])
			if e!=nil {return nil,fmt.Errorf("invalid numeric field")}
			values[i]=v
		}
		id,t,home,cost:=values[0],values[1],values[2],values[3]
		if id<0||t<0||t>100000||home<0||home>=workers||cost<1||cost>100||seen[id]||row[4]=="" {
			return nil,fmt.Errorf("invalid job identity or bounds")
		}
		seen[id]=true
		data[row[0]]=append(data[row[0]],job{id,t,home,cost,row[4]})
	}
	return data,nil
}

func earlier(a,b job) bool {
	if a.release!=b.release {return a.release<b.release}
	return a.id<b.id
}

func model(train []job) (map[string]int,int) {
	classes:=map[string]pair{}
	total:=0
	for _,j:=range train {
		p:=classes[j.class]
		classes[j.class]=pair{p.sum+j.cost,p.count+1}
		total+=j.cost
	}
	guess:=map[string]int{}
	for class,p:=range classes {guess[class]=p.sum/p.count}
	return guess,total/len(train)
}

func replay(name,policy string, input []job, estimates map[string]int, fallback int, w *csv.Writer) {
	jobs:=append([]job(nil),input...)
	sort.Slice(jobs,func(i,j int)bool{return earlier(jobs[i],jobs[j])})
	var free [workers]int
	now:=0
	guess:=func(j job)int {if p,ok:=estimates[j.class];ok{return p};return fallback}
	for len(jobs)>0 {
		for worker:=0;worker<workers;worker++ {
			if free[worker]>now {continue}
			selected:=-1
			if policy=="steal" {
				for i,j:=range jobs {
					if j.release>now {break}
					if j.home==worker {selected=i}
				}
				for offset:=1;selected<0&&offset<workers;offset++ {
					target:=(worker+offset)%workers
					for i,j:=range jobs {
						if j.release>now {break}
						if j.home==target {selected=i;break}
					}
				}
			} else {
				for i,j:=range jobs {
					if j.release>now {break}
					if selected<0||guess(j)>guess(jobs[selected]) {selected=i}
				}
				if selected>=0 && now-jobs[0].release>=ageLimit { selected=0 }
			}
			if selected<0 {continue}
			j:=jobs[selected]
			jobs=append(jobs[:selected],jobs[selected+1:]...)
			free[worker]=now+j.cost
			row:=[]string{name,policy,strconv.Itoa(j.id),strconv.Itoa(j.release),
				strconv.Itoa(j.home),strconv.Itoa(worker),strconv.Itoa(j.cost),
				strconv.Itoa(guess(j)),strconv.Itoa(now),strconv.Itoa(free[worker])}
			if err:=w.Write(row);err!=nil {panic(err)}
		}
		if len(jobs)==0 {break}
		next:=1<<30
		for _,t:=range free {if t>now&&t<next {next=t}}
		for _,j:=range jobs {if j.release>now&&j.release<next {next=j.release}}
		if next==1<<30 {panic("no future event with pending jobs")}
		now=next
	}
}

func run(path string) error {
	data,err:=load(path)
	if err!=nil {return err}
	train:=data["train"]
	if len(train)==0||len(data)!=4 {return fmt.Errorf("training and three test cohorts required")}
	end:=0
	for _,j:=range train {if t:=j.release+j.cost;t>end {end=t}}
	for _,name:=range []string{"steady","bursty","drift"} {
		if len(data[name])==0 {return fmt.Errorf("missing test cohort")}
		for _,j:=range data[name] {if j.release<=end {return fmt.Errorf("training overlaps test")}}
	}
	guesses,fallback:=model(train)
	w:=csv.NewWriter(os.Stdout)
	if err:=w.Write([]string{"scenario","policy","id","release","home","worker","cost","estimate","start","finish"});err!=nil {return err}
	for _,name:=range []string{"steady","bursty","drift"} {
		for _,policy:=range []string{"steal","predict"} {replay(name,policy,data[name],guesses,fallback,w)}
	}
	w.Flush()
	return w.Error()
}
func main() {
	if len(os.Args)!=2 {fmt.Fprintln(os.Stderr,"usage: scheduler TRACE.csv");os.Exit(2)}
	if err:=run(os.Args[1]);err!=nil {fmt.Fprintln(os.Stderr,err);os.Exit(1)}
}

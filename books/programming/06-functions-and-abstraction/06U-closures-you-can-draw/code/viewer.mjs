import {readFileSync} from "node:fs";
import {strict as assert} from "node:assert";

function native(start, extra) {
    let count = start;
    const top = amount => { count += amount; return count; };
    const makeNested = bonus => amount => { count += amount; return count + bonus; };
    return [top,makeNested(extra)];
}

function frame(id,parent,entries) {
    return {id,parent,bindings:new Map(entries.map(([name,value])=>[name,{value}]))};
}
function resolve(start,name) {
    for (let env=start;env!==null;env=env.parent) {
        if (env.bindings.has(name)) return [env.id,env.bindings.get(name)];
    }
    throw Error("unbound "+name);
}

const global=frame("root",null,[["count",1000000],["bonus",0]]);
const a=frame("A",global,[["count",0]]);
const b=frame("B",global,[["count",100]]);
const ac=frame("A.child",a,[["bonus",10]]);
const bc=frame("B.child",b,[["bonus",20]]);
const [an,acn]=native(0,10), [bn,bcn]=native(100,20);
const table=new Map([["A",[a,an]],["B",[b,bn]],["A.child",[ac,acn]],["B.child",[bc,bcn]]]);

function useFromShadow(fn,amount) {
    const count=1000000;
    assert.equal(count,1000000);
    return fn(amount);
}
function run(input) {
    const lines=input.split(/\r?\n/).filter(l=>l.trim()!=="");
    console.log("step,action,closure,defined_in,count_owner,bonus_owner,result,A,B");
    for (const [i,line] of lines.entries()) {
        const words=line.trim().split(/\s+/);
        const [action,id,raw]=words;
        if (!["call","peek","shadow"].includes(action) ||
            words.length!==(action==="peek"?2:3) ||
            (action!=="peek" && !/^-?\d{1,3}$/.test(raw)) || !table.has(id))
            throw Error("invalid operation");
        const amount=action==="peek"?0:Number(raw);
        const [env,fn]=table.get(id);
        const [owner,cell]=resolve(env,"count");
        const [bonusOwner,bonus]=resolve(env,"bonus");
        cell.value+=amount;
        const result=action==="shadow"?useFromShadow(fn,amount):fn(amount);
        assert.equal(result,cell.value+bonus.value);
        console.log([i+1,action,id,env.id,owner,bonusOwner,result,
                     resolve(a,"count")[1].value,resolve(b,"count")[1].value].join(","));
    }
}
run(readFileSync(process.argv[2],"utf8"));


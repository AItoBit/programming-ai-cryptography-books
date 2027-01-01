export function parseTrace(raw) {
    const rows=raw.trim().split(/\r?\n/).slice(1);
    const frames=new Set(["root","A","B","A.child","B.child"]);
    return rows.map((text,index)=>{
        const parts=text.split(",");
        const [step,action,closure,env,owner,bonus,result,a,b]=parts;
        if(parts.length!==9 || Number(step)!==index+1 ||
           ![closure,env,owner,bonus].every(f=>frames.has(f)) ||
           !["call","peek","shadow"].includes(action) ||
           ![result,a,b].every(x=>/^-?\d+$/.test(x))) throw Error("Invalid trace");
        return {step,action,closure,env,owner,bonus,result,a,b};
    });
}
if(typeof document!=="undefined") {
    const by=id=>document.getElementById(id);
    const selector=by("step"), prev=by("previous"), next=by("next");
    try {
        const response=await fetch("../data/trace.csv");
        if(!response.ok) throw Error("Trace download failed");
        const trace=parseTrace(await response.text());
        if(trace.length===0) throw Error("Empty trace");
        for(const x of trace) selector.add(new Option(x.step+" · "+x.action+" "+x.closure,x.step));
        const show=()=>{
            const i=selector.selectedIndex, x=trace[i];
            by("countA").textContent=x.a;
            by("countB").textContent=x.b;
            by("observation").textContent=
                x.action+" "+x.closure+" returns "+x.result+
                ". count resolved in "+x.owner+" and bonus in "+x.bonus+".";
            for(const id of ["root","A","B","A.child","B.child"])
                by(id).setAttribute("aria-current",String(id===x.owner||id===x.bonus));
            prev.disabled=i===0;
            next.disabled=i===trace.length-1;
        };
        prev.addEventListener("click",()=>{selector.selectedIndex--;show();});
        next.addEventListener("click",()=>{selector.selectedIndex++;show();});
        selector.addEventListener("change",show);
        show();
    } catch(err) {
        by("observation").textContent=err.message;
        prev.disabled=next.disabled=selector.disabled=true;
    }
}

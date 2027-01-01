type Ready = { tag: "ready"; total: number };
type Open = { tag: "open"; total: number };
type Closed = { tag: "closed"; total: number };
const ready = (): Ready => ({tag:"ready",total:0});
const connect = (s: Ready): Open => ({tag:"open",total:s.total});
const send = (s: Open,n: number): Open => ({tag:"open",total:s.total+n});
const finish = (s: Open): Closed => ({tag:"closed",total:s.total});
const report = (s: Closed): string => s.tag+":"+s.total;

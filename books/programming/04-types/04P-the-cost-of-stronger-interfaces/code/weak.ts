type Client = { tag: "ready" | "open" | "closed"; total: number };
function requireTag(s: Client,tag: Client["tag"]): void {
    if (s.tag !== tag) throw Error("invalid transition");
}
const ready = (): Client => ({tag:"ready",total:0});
function connect(s: Client): Client {
    requireTag(s,"ready"); return {tag:"open",total:s.total};
}
function send(s: Client,n: number): Client {
    requireTag(s,"open"); return {tag:"open",total:s.total+n};
}
function finish(s: Client): Client {
    requireTag(s,"open"); return {tag:"closed",total:s.total};
}
function report(s: Client): string {
    requireTag(s,"closed"); return s.tag+":"+s.total;
}

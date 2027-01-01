enum class Phase { READY, OPEN, CLOSED }
data class Client(val tag: Phase, val total: Int)
fun requireTag(s: Client, tag: Phase) {
    check(s.tag == tag) { "invalid transition" }
}
fun ready(): Client = Client(Phase.READY,0)
fun connect(s: Client): Client { requireTag(s,Phase.READY); return Client(Phase.OPEN,s.total) }
fun send(s: Client,n: Int): Client { requireTag(s,Phase.OPEN); return Client(Phase.OPEN,s.total+n) }
fun finish(s: Client): Client { requireTag(s,Phase.OPEN); return Client(Phase.CLOSED,s.total) }
fun report(s: Client): String { requireTag(s,Phase.CLOSED); return "closed:"+s.total }

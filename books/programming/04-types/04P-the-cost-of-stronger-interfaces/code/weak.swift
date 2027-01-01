import Glibc
enum Phase { case ready, open, closed }
struct Client { let tag: Phase; let total: Int }
func requireTag(_ s: Client, _ tag: Phase) {
    if s.tag != tag { print("invalid transition"); exit(2) }
}
func ready() -> Client { Client(tag: .ready,total: 0) }
func connect(_ s: Client) -> Client { requireTag(s,.ready); return Client(tag: .open,total: s.total) }
func send(_ s: Client, _ n: Int) -> Client { requireTag(s,.open); return Client(tag: .open,total: s.total+n) }
func finish(_ s: Client) -> Client { requireTag(s,.open); return Client(tag: .closed,total: s.total) }
func report(_ s: Client) -> String { requireTag(s,.closed); return "closed:"+String(s.total) }

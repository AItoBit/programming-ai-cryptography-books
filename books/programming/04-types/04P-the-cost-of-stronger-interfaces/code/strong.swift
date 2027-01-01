enum Ready {}
enum Open {}
enum Closed {}
struct Client<Phase> { let total: Int }
func ready() -> Client<Ready> { Client(total: 0) }
func connect(_ s: Client<Ready>) -> Client<Open> { Client(total: s.total) }
func send(_ s: Client<Open>, _ n: Int) -> Client<Open> { Client(total: s.total+n) }
func finish(_ s: Client<Open>) -> Client<Closed> { Client(total: s.total) }
func report(_ s: Client<Closed>) -> String { "closed:"+String(s.total) }

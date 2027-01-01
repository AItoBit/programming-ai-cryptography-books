sealed interface Client
class Ready internal constructor(val total: Int) : Client
class Open internal constructor(val total: Int) : Client
class Closed internal constructor(val total: Int) : Client
fun ready(): Ready = Ready(0)
fun connect(s: Ready): Open = Open(s.total)
fun send(s: Open, n: Int): Open = Open(s.total + n)
fun finish(s: Open): Closed = Closed(s.total)
fun report(s: Closed): String = "closed:" + s.total

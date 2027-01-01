import gleam/int
import gleam/list
import gleam/string

type Queue {
  Queue(front: List(Int), back: List(Int))
}
const empty = Queue([], [])

@external(erlang, "broker_ffi", "read_line")
fn read_line() -> Result(String, Nil)

@external(erlang, "broker_ffi", "write_line")
fn write_line(value: String) -> Nil

pub fn main() {
  loop(empty)
}

fn loop(q: Queue) -> Nil {
  case read_line() {
    Error(_) -> Nil
    Ok(line) -> {
      let #(answer, next) = command(string.split(line, " "), q)
      write_line(answer)
      loop(next)
    }
  }
}

fn number(text: String) -> Result(Int, Nil) {
  case int.parse(text) {
    Ok(n) if n >= 0 && n <= 9999 -> Ok(n)
    _ -> Error(Nil)
  }
}

fn decode(items: List(String), acc: List(Int)) -> Result(List(Int), Nil) {
  case items {
    [] -> Ok(list.reverse(acc))
    [item, ..rest] ->
      case number(item) {
        Ok(n) -> decode(rest, [n, ..acc])
        Error(_) -> Error(Nil)
      }
  }
}

fn take(q: Queue) -> #(String, Queue) {
  case q {
    Queue([n, ..rest], back) -> #("V " <> int.to_string(n), Queue(rest, back))
    Queue([], []) -> #("EMPTY", q)
    Queue([], back) -> take(Queue(list.reverse(back), []))
  }
}

fn command(parts: List(String), q: Queue) -> #(String, Queue) {
  case parts {
    ["P", value] ->
      case number(value) {
        Ok(n) -> #("OK", Queue(q.front, [n, ..q.back]))
        Error(_) -> #("ERR", q)
      }
    ["T"] -> take(q)
    ["S"] ->
      case list.append(q.front, list.reverse(q.back)) {
        [] -> #("S", q)
        snapshot -> #("S " <> string.join(list.map(snapshot, int.to_string), ","), q)
      }
    ["R"] -> #("OK", empty)
    ["R", data] ->
      case decode(string.split(data, ","), []) {
        Ok(snapshot) -> #("OK", Queue(snapshot, []))
        Error(_) -> #("ERR", q)
      }
    _ -> #("ERR", q)
  }
}

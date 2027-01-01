type op = Add | Sub | Mul
type expr = Lit of int64 | Input | Bin of op * expr * expr
exception Invalid

let guard n =
  if n < -1000000L || n > 1000000L then raise Invalid else n

let decimal token =
  let n = String.length token in
  let first = if n > 0 && token.[0] = '-' then 1 else 0 in
  if first >= n then raise Invalid;
  for i = first to n - 1 do
    if token.[i] < '0' || token.[i] > '9' then raise Invalid
  done;
  match Int64.of_string_opt token with
  | Some value -> guard value
  | None -> raise Invalid

let parse source =
  let tokens = String.split_on_char ' ' source |> List.filter ((<>) "") in
  if List.length tokens > 127 then raise Invalid;
  let rec read = function
    | [] -> raise Invalid
    | "x" :: rest -> Input, rest
    | ("add" | "sub" | "mul" as tag) :: rest ->
        let op = match tag with "add" -> Add | "sub" -> Sub | _ -> Mul in
        let a, rest = read rest in
        let b, rest = read rest in
        Bin(op, a, b), rest
    | n :: rest -> Lit(decimal n), rest
  in
  match read tokens with
  | result, [] -> result
  | _ -> raise Invalid

let rec eval x = function
  | Lit n -> n
  | Input -> x
  | Bin(op, a, b) ->
      let lhs = eval x a in
      let rhs = eval x b in
      let arithmetic = match op with Add -> Int64.add | Sub -> Int64.sub | Mul -> Int64.mul in
      guard (arithmetic lhs rhs)

let rec rust = function
  | Lit n -> Printf.sprintf "%Ldi64" n
  | Input -> "x"
  | Bin(op, a, b) ->
      let symbol = match op with Add -> "+" | Sub -> "-" | Mul -> "*" in
      Printf.sprintf "w((%s) %s (%s))" (rust a) symbol (rust b)

let emit ast =
  Printf.printf {|fn fail() -> ! { eprintln!("contract error"); std::process::exit(65); }
fn w(n:i64) -> i64 { if !(-1_000_000..=1_000_000).contains(&n) { fail() } n }
fn main() {
    let args:Vec<_> = std::env::args().collect();
    if args.len() != 2 { fail() }
    let token = &args[1];
    let digits = token.strip_prefix('-').unwrap_or(token);
    if digits.is_empty() || !digits.bytes().all(|x| x.is_ascii_digit()) { fail() }
    let _x = w(token.parse::<i64>().unwrap_or_else(|_| fail()));
    let x = _x;
    let _ = x;
    println!("{}", %s);
}
|} (rust ast)

let () =
  try
    match Array.to_list Sys.argv with
    | [_; "eval"; source; input] -> Printf.printf "%Ld\n" (eval (decimal input) (parse source))
    | [_; "emit"; source] -> emit (parse source)
    | _ -> raise Invalid
  with Invalid ->
    prerr_endline "contract error";
    exit 65

(* The two handlers observe the same syntax, with different result types. *)
type operation = Bump of int | Cancel
type status = Finished | Cancelled

let decode = function
  | '+' -> Bump 1 | '-' -> Bump (-1) | '!' -> Cancel
  | _ -> invalid_arg "invalid operation"

let rec preserve state = function
  | [] -> (Finished, state)
  | Cancel :: _ -> (Cancelled, state)
  | Bump d :: tail -> preserve (state + d) tail

let rec lose state = function
  | [] -> Ok state
  | Cancel :: _ -> Error ()
  | Bump d :: tail -> lose (state + d) tail

let row text =
  match String.split_on_char ',' text with
  | [initial;program] ->
      let n = int_of_string initial in
      if n < -1000000 || n > 1000000 || String.length program > 10000 then
        invalid_arg "fixture outside integer or trace bound";
      let ops = List.init (String.length program) (fun i -> decode program.[i]) in
      let status,kept = preserve n ops in
      let observed,rolled = match lose n ops with
        | Ok value -> Finished,value | Error () -> Cancelled,n
      in
      if status <> observed then failwith "handler status mismatch";
      let label = if status = Cancelled then "cancel" else "ok" in
      Printf.printf "%s,%s,%s,%d,%d\n" initial program label kept rolled
  | _ -> invalid_arg "expected initial,program"

let () =
  if Array.length Sys.argv <> 2 then invalid_arg "usage: effects TRACE";
  let input = open_in Sys.argv.(1) in
  Fun.protect ~finally:(fun () -> close_in input) (fun () ->
    try while true do row (input_line input) done with End_of_file -> ())

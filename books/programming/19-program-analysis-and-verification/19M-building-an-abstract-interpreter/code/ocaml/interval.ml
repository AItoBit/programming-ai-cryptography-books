module IntSet = Set.Make (Int)

type bounds = { low : int; high : int }
type program = { name : string; seed : int; steps : int; left : int; right : int; target : int }

let reject message = invalid_arg message

let parse_number word =
  let start = if String.starts_with ~prefix:"-" word then 1 else 0 in
  let length = String.length word in
  if length <= start || length - start > 7 then reject "expected a bounded decimal integer";
  for i = start to length - 1 do
    if word.[i] < '0' || word.[i] > '9' then reject "expected ASCII decimal digits"
  done;
  let value = int_of_string word in
  if abs value > 1_000_000 then reject "literal outside the supported range";
  value

let valid_name name =
  String.length name > 0 &&
  String.for_all (function
    | 'a' .. 'z' | 'A' .. 'Z' | '0' .. '9' | '_' | '-' -> true
    | _ -> false) name

let parse line =
  match String.split_on_char '\t' line with
  | [name; seed; steps; left; right; target] when valid_name name ->
      let seed = parse_number seed and steps = parse_number steps
      and left = parse_number left and right = parse_number right
      and target = parse_number target in
      if steps < 0 || steps > 12 then reject "step count must be in 0..12";
      if left > right then reject "deltas must be ordered";
      { name; seed; steps; left; right; target }
  | _ -> reject "expected a name and five tab-separated decimal integers"

let analyze program =
  let rec go remaining bounds =
    if remaining = 0 then bounds
    else
      let next = { low = bounds.low + program.left; high = bounds.high + program.right } in
      go (remaining - 1) next
  in
  go program.steps { low = program.seed; high = program.seed }

let concrete program =
  let rec go remaining reached =
    if remaining = 0 then reached
    else
      let next = IntSet.fold (fun value acc ->
        IntSet.add (value + program.left) (IntSet.add (value + program.right) acc)
      ) reached IntSet.empty in
      go (remaining - 1) next
  in
  go program.steps (IntSet.singleton program.seed)

let parity value = ((value mod 2) + 2) mod 2

let report program =
  let bounds = analyze program in
  let reached = concrete program in
  let alarm = bounds.low <= program.target && program.target <= bounds.high in
  let known_parity = parity program.left = 0 && parity program.right = 0 in
  let refined_alarm = alarm && (not known_parity || parity program.seed = parity program.target) in
  let violation = IntSet.mem program.target reached in
  let values = String.concat "," (List.map string_of_int (IntSet.elements reached)) in
  Printf.printf "%s\t%d\t%d\t%b\t%b\t%b\t%s\n"
    program.name bounds.low bounds.high alarm refined_alarm violation values

let () =
  let rec read () =
    match input_line stdin with
    | line -> report (parse line); read ()
    | exception End_of_file -> ()
  in
  try read () with
  | Invalid_argument message ->
      Printf.eprintf "invalid input: %s\n" message;
      exit 2

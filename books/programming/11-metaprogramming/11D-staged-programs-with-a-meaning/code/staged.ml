let rec horner coefficients x =
  match coefficients with
  | [] -> 0
  | coefficient :: rest -> coefficient + x * horner rest x

let from_powers coefficients x =
  let rec walk power sum = function
    | [] -> sum
    | coefficient :: rest -> walk (power*x) (sum+coefficient*power) rest
  in walk 1 0 coefficients

let rec emit coefficients x =
  match coefficients with
  | [] -> .<0>.
  | coefficient :: rest ->
      let suffix = emit rest x in
      .< coefficient + .~x * .~suffix >.

let specialize coefficients = .<fun x -> .~(emit coefficients .<x>.)>.

let write path text =
  let file = open_out_bin path in
  Fun.protect ~finally:(fun () -> close_out file)
    (fun () -> output_string file text)

let verify coefficients =
  let code = specialize coefficients in
  let compiled = Runcode.run code in
  for x = 0 to 3 do
    let oracle = from_powers coefficients x in
    if compiled x <> oracle || horner coefficients x <> oracle then
      failwith "specialization changed arithmetic"
  done;
  Format.asprintf "%a" Codelib.format_code (Codelib.close_code code)

let () =
  let output = Sys.argv.(1) in
  if Sys.int_size < 31 then failwith "integer representation too small";
  if from_powers [2;3;4] 5 <> 117 then failwith "hand example failed";
  if Runcode.run (specialize [2;3;4]) 5 <> 117 then failwith "staged hand example failed";
  if Runcode.run (specialize [0;0;0]) 3 <> 0 then failwith "zero polynomial failed";
  let empty = verify [] in
  write (Filename.concat output "empty.ml") ("let polynomial = (" ^ empty ^ ")\n");
  let manifest = Buffer.create 1024 in
  Buffer.add_string manifest "degree,coefficients,body_ast_nodes\n";
  for degree = 0 to 16 do
    let coeffs = List.init (degree+1) (fun i -> 1+(degree*3+i*7) mod 9) in
    let expression = verify coeffs in
    let name = Printf.sprintf "degree_%02d.ml" degree in
    write (Filename.concat output name) ("let polynomial = (" ^ expression ^ ")\n");
    Printf.bprintf manifest "%d,%d,%d\n" degree (degree+1) (1+4*(degree+1))
  done;
  write (Filename.concat output "syntax.csv") (Buffer.contents manifest);
  Printf.printf "72 differential point evaluations and two additional staged fixtures passed.\n"

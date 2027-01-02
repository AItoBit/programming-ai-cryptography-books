type expr = Lit of int | Public | Private | Plus of expr * expr
type command = Skip | Low of expr | High of expr | Seq of command * command
             | Branch of expr * command * command
type store = { low : int; high : int }

let rec hidden = function
  | Lit _ | Public -> false
  | Private -> true
  | Plus (a,b) -> hidden a || hidden b

let rec eval s = function
  | Lit n -> n | Public -> s.low | Private -> s.high
  | Plus (a,b) -> eval s a + eval s b

let rec check pc = function
  | Skip | High _ -> true
  | Low e -> not pc && not (hidden e)
  | Seq (a,b) -> check pc a && check pc b
  | Branch (e,a,b) ->
    let next = pc || hidden e in
    check next a && check next b

let rec run s = function
  | Skip -> s
  | Low e -> {s with low = eval s e}
  | High e -> {s with high = eval s e}
  | Seq (a,b) -> run (run s a) b
  | Branch (e,a,b) -> run s (if eval s e = 0 then a else b)

let observe s c = if check false c then Some (run s c).low else None
let implicit = Branch (Private, Low (Lit 7), Low (Lit 9))
let harmless = Branch (Private, High (Lit 7), Skip)

let () =
  let a = {low=3; high=0} and b = {low=3; high=1} in
  assert (observe a implicit = None);
  assert (observe a (Low Private) = None);
  assert (observe a harmless = Some 3 && observe b harmless = Some 3);
  assert ((run a implicit).low = 7 && (run b implicit).low = 9);
  let exprs = [Lit 0; Lit 1; Public; Private; Plus (Public, Lit 2); Plus (Public, Private)] in
  let atom = Skip :: List.concat_map (fun e -> [Low e; High e]) exprs in
  let pairs = List.concat_map (fun x -> List.map (fun y -> x,y) atom) atom in
  let commands = atom @ List.map (fun (x,y) -> Seq (x,y)) pairs @
    List.concat_map (fun e -> List.map (fun (x,y) -> Branch (e,x,y)) pairs) exprs in
  let literals = [0; 1; 5; 9] in
  let accepted = ref 0 and compared = ref 0 in
  List.iter (fun c ->
    if check false c then (
      incr accepted;
      List.iter (fun low -> List.iter (fun high1 -> List.iter (fun high2 ->
        let s = {low; high=high1} and t = {low; high=high2} in
        assert (observe s c = observe t c);
        if check true c then assert ((run s c).low = low);
        incr compared
      ) literals) literals) literals
    )
  ) commands;
  Printf.printf "Generated %d commands; %d accepted; %d pairs of stores checked.\n"
    (List.length commands) !accepted !compared

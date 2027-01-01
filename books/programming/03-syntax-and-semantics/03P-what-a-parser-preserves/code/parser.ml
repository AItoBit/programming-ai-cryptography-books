type token = { k : char; lo : int; hi : int }
type node = Atom of token | Group of token * node * token | Plus of node * token * node
exception Syntax of string * int
let ws = function ' '|'\t'|'\r'|'\n'|'\012' -> true | _ -> false
let letter c = ('a' <= c && c <= 'z') || ('A' <= c && c <= 'Z')
let rest c = letter c || ('0' <= c && c <= '9') || c = '_'
let scan s =
  let n = String.length s in
  let rec until pred i = if i < n && pred s.[i] then until pred (i+1) else i in
  let rec loop i acc =
    if i = n then List.rev acc else
    let k,j = match s.[i] with
      | c when ws c -> 'W', until ws (i+1)
      | '#' -> 'C', until (function '\r'|'\n' -> false | _ -> true) (i+1)
      | c when letter c -> 'A', until rest (i+1)
      | ('+'|'('|')') as c -> c,i+1
      | _ -> 'X',i+1
    in loop j ({k;lo=i;hi=j}::acc)
  in loop 0 []
let rec start = function Atom t | Group(t,_,_) -> t.lo | Plus(l,_,_) -> start l
let rec stop = function Atom t | Group(_,_,t) -> t.hi | Plus(_,_,r) -> stop r
let range a b = Printf.sprintf "%d-%d" a b
let show_tree tree =
  let buf = Buffer.create 128 in
  let put = Buffer.add_string buf in
  let rec emit = function
    | Atom t -> put ("A:" ^ range t.lo t.hi)
    | Group(l,v,r) -> put ("G:" ^ range l.lo r.hi ^ "("); emit v; put ")"
    | Plus(l,p,r) -> put ("P:" ^ range (start l) (stop r) ^ "@" ^ string_of_int p.lo ^ "(");
                   emit l; put ","; emit r; put ")"
  in emit tree; Buffer.contents buf
let parse n tokens =
  let ts = Array.of_list tokens in
  let m = Array.length ts and i = ref 0 in
  if m > 64 then raise (Syntax ("limit",ts.(64).lo));
  let peek () = if !i < m then Some ts.(!i) else None in
  let take () = let t = ts.(!i) in incr i; t in
  let fail = function
    | None -> raise (Syntax ("incomplete",n))
    | Some t -> raise (Syntax ("unexpected",t.lo)) in
  let rec expr () =
    let rec more left = match peek () with
      | Some {k='+';_} -> let op = take () in let right = factor () in more (Plus(left,op,right))
      | _ -> left
    in more (factor ())
  and factor () =
    match peek () with
    | Some {k='A';_} -> Atom (take ())
    | Some {k='(';_} ->
      let l = take () in let child = expr () in
      (match peek () with Some {k=')';_} -> Group(l,child,take ()) | t -> fail t)
    | t -> fail t
  in
  let result = expr () in
  (match peek () with Some t -> fail (Some t) | None -> result)
let inspect source =
  let all = scan source in
  let significant = List.filter (fun t -> t.k <> 'W' && t.k <> 'C') all in
  let answer = try "ok:" ^ show_tree (parse (String.length source) significant) with
    | Syntax (s,i) -> s ^ ":" ^ string_of_int i
  in answer ^ "|" ^ String.concat "," (List.map (fun t -> String.make 1 t.k ^ ":" ^ range t.lo t.hi) all)
let read name =
  let in_channel = open_in_bin name in
  Fun.protect ~finally:(fun () -> close_in in_channel)
    (fun () -> really_input_string in_channel (in_channel_length in_channel))
let () = for i=1 to Array.length Sys.argv-1 do print_endline (inspect (read Sys.argv.(i))) done


type term = LitInt | LitBool | Name of string | Fn of string * term
          | Call of term * term | Let of string * term * term
          | Pair of term * term | If of term * term * term
type sexpr = Atom of string | Group of sexpr list
exception Rejected of string
let fail reason = raise (Rejected reason)
let lex line =
  let b = Buffer.create (String.length line + 16) in
  String.iter (function
    | ('(' | ')') as c -> Buffer.add_char b ' '; Buffer.add_char b c; Buffer.add_char b ' '
    | '\t' | '\r' | '\011' | '\012' -> Buffer.add_char b ' '
    | c -> Buffer.add_char b c) line;
  List.filter ((<>) "") (String.split_on_char ' ' (Buffer.contents b))
let read words =
  let rec one = function
    | [] | ")"::_ -> fail "syntax"
    | "("::tail -> group [] tail
    | word::tail -> Atom word, tail
  and group acc = function
    | [] -> fail "syntax"
    | ")"::tail -> Group (List.rev acc),tail
    | words -> let node,tail = one words in group (node::acc) tail
  in match one words with x,[] -> x | _ -> fail "syntax"
let identifier word =
  let alphabet c = ('a' <= c && c <= 'z') || ('A' <= c && c <= 'Z') || c = '_' in
  let tail c = alphabet c || ('0' <= c && c <= '9') in
  String.length word > 0 && alphabet word.[0] && String.for_all tail word &&
  not (List.mem word ["true";"false";"fn";"call";"let";"pair";"if"])
let integer word =
  String.length word > 0 && String.for_all (fun c -> '0' <= c && c <= '9') word
let rec decode = function
  | Atom "true" | Atom "false" -> LitBool
  | Atom s when integer s -> LitInt
  | Atom s when identifier s -> Name s
  | Group [Atom "fn"; Atom x; b] when identifier x -> Fn(x,decode b)
  | Group [Atom "call"; f; x] -> Call(decode f,decode x)
  | Group [Atom "let"; Atom x; a; b] when identifier x -> Let(x,decode a,decode b)
  | Group [Atom "pair"; a; b] -> Pair(decode a,decode b)
  | Group [Atom "if"; q; y; n] -> If(decode q,decode y,decode n)
  | _ -> fail "syntax"

type ty = I | B | Var of int | Arrow of ty * ty | Product of ty * ty
module Vars = Set.Make(Int)
type scheme = Vars.t * ty
type context = (string * scheme) list
type state = { mutable next : int; mutable equations : (int * ty) list }
let fresh s = let id = s.next in s.next <- id+1; Var id
let rec normalize s = function
  | Var v as t -> (match List.assoc_opt v s.equations with Some rhs -> normalize s rhs | None -> t)
  | Arrow(a,b) -> Arrow(normalize s a,normalize s b)
  | Product(a,b) -> Product(normalize s a,normalize s b)
  | t -> t
let rec free = function
  | I | B -> Vars.empty
  | Var v -> Vars.singleton v
  | Arrow(a,b) | Product(a,b) -> Vars.union (free a) (free b)
let rec unify s x y =
  match normalize s x, normalize s y with
  | a,b when a = b -> ()
  | Var v,t | t,Var v ->
    if Vars.mem v (free t) then fail "occurs";
    s.equations <- (v,t)::s.equations
  | Arrow(a,b),Arrow(c,d) | Product(a,b),Product(c,d) ->
    unify s a c; unify s b d
  | _ -> fail "mismatch"
let generalize s (env:context) t =
  let t = normalize s t in
  let env_vars = List.fold_left (fun acc (_, (bound, body)) ->
    Vars.union acc (Vars.diff (free (normalize s body)) bound)) Vars.empty env in
  Vars.diff (free t) env_vars,t
let instantiate s ((bound, ty):scheme) =
  let mapping = List.map (fun v -> v,fresh s) (Vars.elements bound) in
  let rec visit = function
    | Var v as t -> Option.value (List.assoc_opt v mapping) ~default:t
    | Arrow(a,b) -> Arrow(visit a,visit b)
    | Product(a,b) -> Product(visit a,visit b)
    | t -> t
  in visit (normalize s ty)
let rec infer s env = function
  | LitInt -> I
  | LitBool -> B
  | Name x ->
    (match List.assoc_opt x env with Some q -> instantiate s q | None -> fail "unbound")
  | Fn(x,b) ->
    let t = fresh s in let u = infer s ((x,(Vars.empty,t))::env) b in Arrow(t,u)
  | Call(f,x) ->
    let g = infer s env f in let a = infer s env x in let out = fresh s in
    unify s g (Arrow(a,out)); out
  | Let(x,rhs,b) ->
    let t = infer s env rhs in infer s ((x,generalize s env t)::env) b
  | Pair(a,b) -> let x = infer s env a in let y = infer s env b in Product(x,y)
  | If(q,y,n) ->
    unify s (infer s env q) B;
    let a = infer s env y in let b = infer s env n in unify s a b; a

let print_type root =
  let seen = Hashtbl.create 16 in
  let rec fmt = function
    | I -> "Int"
    | B -> "Bool"
    | Var v ->
      let i = match Hashtbl.find_opt seen v with
        | Some i -> i
        | None -> let i = Hashtbl.length seen in Hashtbl.add seen v i; i in
      "t" ^ string_of_int i
    | Arrow(a,b) -> let l = fmt a in let r = fmt b in "(" ^ l ^ "->" ^ r ^ ")"
    | Product(a,b) -> let l = fmt a in let r = fmt b in "(" ^ l ^ "*" ^ r ^ ")"
  in fmt root

let report line =
  try
    if not (String.for_all (fun c -> Char.code c < 128) line) then fail "syntax";
    let words = lex line in
    if List.length words > 500 then fail "syntax";
    let e = decode (read words) in
    let s = {next=0; equations=[]} in
    let t = infer s [] e in
    "ok:" ^ print_type (normalize s t)
  with Rejected e -> "error:" ^ e

let () = try while true do print_endline (report (read_line ())) done with End_of_file -> ()


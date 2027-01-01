open Geometry
let bounds_text (a,b,c,d) = Printf.sprintf "%d:%d:%d:%d" a b c d
let report (type shape) (module M:RECT with type t=shape) = function
  | [a;b;c;d;e;f;g;h;dx;dy;x;y] ->
    (match M.make(a,b,c,d),M.make(e,f,g,h) with
    | Some left,Some right ->
      let show = function None -> "-" | Some r -> bounds_text (M.bounds r) in
      let i = M.intersect left right in
      assert (show i = show (M.intersect right left));
      let t = M.translate left (dx,dy) in
      Option.iter (fun r -> assert (M.area r = M.area left)) t;
      String.concat "," [bounds_text (M.bounds left);Int64.to_string (M.area left);
                         (if M.contains left (x,y) then "1" else "0");show t;show i]
    | _ -> "invalid")
  | _ -> failwith "expected twelve fields"
let () =
  try while true do
    let line = read_line () in
    let inputs = String.split_on_char ' ' line |> List.filter ((<>) "") |> List.map int_of_string in
    let a = report (module Corners) inputs and b = report (module Extent) inputs in
    assert(a=b);print_endline a
  done with End_of_file -> ()


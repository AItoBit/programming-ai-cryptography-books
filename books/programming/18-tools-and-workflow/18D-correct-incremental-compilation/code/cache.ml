type node = { source : int; deps : int list }
type key = int * int list
type entry = { key : key; value : int }

let read_graph filename =
  let file = open_in filename in
  Fun.protect ~finally:(fun () -> close_in file) (fun () ->
    let rec rows acc =
      match input_line file with
      | line ->
          let words = List.filter (fun s -> s <> "") (String.split_on_char ' ' (String.trim line)) in
          (match List.map int_of_string words with
           | [] -> invalid_arg "empty node"
           | source :: deps -> rows ({ source; deps } :: acc))
      | exception End_of_file -> Array.of_list (List.rev acc)
    in rows [])

let add x y =
  if x < 0 || y < 0 || x > max_int - y then invalid_arg "sum out of machine range";
  x + y

let evaluate (source, deps) = List.fold_left add source deps

let build ?old ?(same = ( = )) graph =
  let count = Array.length graph in
  Option.iter (fun entries ->
      if Array.length entries <> count then invalid_arg "cache shape differs") old;
  Array.iteri (fun i node ->
      if node.source < 0 || List.exists (fun d -> d < 0 || d >= i) node.deps then
        invalid_arg "invalid source or dependency outside earlier prefix") graph;
  let outputs = Array.make count 0 in
  let entries = Array.make count { key = (0, []); value = 0 } in
  let rebuilt = ref [] in
  Array.iteri (fun i node ->
      let key = (node.source, List.map (Array.get outputs) node.deps) in
      let value =
        match old with
        | Some cache when same cache.(i).key key -> cache.(i).value
        | _ -> rebuilt := i :: !rebuilt; evaluate key
      in
      outputs.(i) <- value;
      entries.(i) <- { key; value }) graph;
  outputs, entries, List.rev !rebuilt

let require ok message = if not ok then failwith message

let reject work =
  match work () with
  | exception Invalid_argument _ -> ()
  | _ -> failwith "expected rejection"

let report label values rebuilt =
  let join xs = String.concat ";" (List.map string_of_int xs) in
  Printf.printf "%s,%s,%s\n" label (join (Array.to_list values)) (join rebuilt)

let () =
  let graph = read_graph Sys.argv.(1) in
  let original, cache, all = build graph in
  require (original = [|2;4;7;10;18;7|] && all = [0;1;2;3;4;5]) "initial";
  let warm, _, none = build ~old:cache graph in
  require (warm = original && none = []) "warm";
  let changed = Array.copy graph in
  changed.(0) <- { changed.(0) with source = 3 };
  let fresh, _, rebuilt_fresh = build changed in
  let incremental, _, rebuilt_edit = build ~old:cache changed in
  require (fresh = [|3;4;8;10;19;7|]) "fresh changed";
  require (incremental = fresh && rebuilt_edit = [0;2;4]) "incremental changed";
  let stale, _, rebuilt_stale = build ~old:cache ~same:(fun (a, _) (b, _) -> a = b) changed in
  require (stale = [|3;4;7;10;18;7|] && rebuilt_stale = [0]) "incomplete key";
  reject (fun () -> build [|{source = 1; deps = [0]}|]);
  reject (fun () -> build [|{source = 1; deps = [1]}; {source = 2; deps = [0]}|]);
  reject (fun () -> build [|{source = max_int; deps = []}; {source = 1; deps = [0]}|]);
  reject (fun () -> build ~old:[||] graph);
  Printf.printf "phase,values,rebuilt\n";
  report "initial" original all;
  report "warm" warm none;
  report "fresh-edit" fresh rebuilt_fresh;
  report "incremental-edit" incremental rebuilt_edit;
  report "incomplete-key" stale rebuilt_stale

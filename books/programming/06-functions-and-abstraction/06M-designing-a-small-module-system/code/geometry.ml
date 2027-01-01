module type RECT = sig
  type t
  val make : int * int * int * int -> t option
  val bounds : t -> int * int * int * int
  val area : t -> int64
  val contains : t -> int * int -> bool
  val translate : t -> int * int -> t option
  val intersect : t -> t -> t option
end

module type REP = sig
  type t
  val pack : int * int * int * int -> t
  val unpack : t -> int * int * int * int
end

module Client (R : REP) : RECT = struct
  type t = R.t
  let within x = -1000000 <= x && x <= 1000000
  let make (a,b,c,d as bounds) =
    if List.for_all within [a;b;c;d] && a<=c && b<=d then Some (R.pack bounds)
    else None
  let bounds = R.unpack
  let area r =
    let a,b,c,d = bounds r in Int64.mul (Int64.of_int (c-a)) (Int64.of_int (d-b))
  let contains r (x,y) =
    let a,b,c,d = bounds r in a<=x && x<c && b<=y && y<d
  let translate r (dx,dy) =
    if not (within dx && within dy) then None
    else let a,b,c,d = bounds r in make(a+dx,b+dy,c+dx,d+dy)
  let intersect left right =
    let a,b,c,d = bounds left in
    let e,f,g,h = bounds right in
    let x,y,z,t = max a e,max b f,min c g,min d h in
    if x<z && y<t then make(x,y,z,t) else None
end

module Corners : RECT = Client(struct
  type t = int * int * int * int
  let pack x = x
  let unpack x = x
end)

module Extent : RECT = Client(struct
  type t = { x:int; y:int; w:int; h:int }
  let pack (a,b,c,d) = {x=a;y=b;w=c-a;h=d-b}
  let unpack r = r.x,r.y,r.x+r.w,r.y+r.h
end)


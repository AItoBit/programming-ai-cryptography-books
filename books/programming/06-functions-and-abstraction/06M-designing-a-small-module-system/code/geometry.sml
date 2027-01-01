signature REP =
sig
  type t
  val pack : int * int * int * int -> t
  val unpack : t -> int * int * int * int
end

functor Client(R : REP) :> RECT =
struct
  type t = R.t
  fun within x = ~1000000 <= x andalso x <= 1000000
  fun make (box as (a,b,c,d)) =
      if List.all within [a,b,c,d] andalso a<=c andalso b<=d
      then SOME (R.pack box) else NONE
  val bounds = R.unpack
  fun area r =
      let val (a,b,c,d) = bounds r
      in IntInf.fromInt(c-a) * IntInf.fromInt(d-b) end
  fun contains r (x,y) =
      let val (a,b,c,d) = bounds r in a<=x andalso x<c andalso b<=y andalso y<d end
  fun translate r (dx,dy) =
      if not (within dx andalso within dy) then NONE
      else let val (a,b,c,d) = bounds r in make(a+dx,b+dy,c+dx,d+dy) end
  fun intersect left right =
      let val (a,b,c,d)=bounds left
          val (e,f,g,h)=bounds right
          val (x,y,z,t)=(Int.max(a,e),Int.max(b,f),Int.min(c,g),Int.min(d,h))
      in if x<z andalso y<t then make(x,y,z,t) else NONE end
end

structure Corners :> RECT = Client(struct
  type t = int * int * int * int
  fun pack x = x
  fun unpack x = x
end)

structure Extent :> RECT = Client(struct
  type t = {x:int,y:int,w:int,h:int}
  fun pack (a,b,c,d) = {x=a,y=b,w=c-a,h=d-b}
  fun unpack {x,y,w,h} = (x,y,x+w,y+h)
end)


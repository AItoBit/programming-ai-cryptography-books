module type RECT = sig
  type t
  val make : int * int * int * int -> t option
  val bounds : t -> int * int * int * int
  val area : t -> int64
  val contains : t -> int * int -> bool
  val translate : t -> int * int -> t option
  val intersect : t -> t -> t option
end
module Corners : RECT
module Extent : RECT

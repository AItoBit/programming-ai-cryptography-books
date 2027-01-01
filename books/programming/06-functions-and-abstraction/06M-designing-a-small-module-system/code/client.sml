use "rect.sig";
use "geometry.sml";

fun intText i = if i<0 then "-" ^ Int.toString (~i) else Int.toString i
fun boundsText (a,b,c,d) = String.concatWith ":" (map intText [a,b,c,d])

functor Driver(M : RECT) =
struct
  fun show NONE = "-"
    | show (SOME r) = boundsText (M.bounds r)
  fun run [a,b,c,d,e,f,g,h,dx,dy,x,y] =
      (case (M.make(a,b,c,d),M.make(e,f,g,h)) of
        (SOME left,SOME right) =>
          let val i=M.intersect left right
              val t=M.translate left (dx,dy)
              val _=if show i=show(M.intersect right left) then () else raise Fail "asymmetric"
              val _=case t of NONE=>() | SOME r=> if M.area r=M.area left then () else raise Fail "area changed"
          in String.concatWith "," [boundsText(M.bounds left),IntInf.toString(M.area left),
                   if M.contains left (x,y) then "1" else "0",show t,show i] end
      | _ => "invalid")
    | run _ = raise Fail "expected twelve fields"
end

structure A = Driver(Corners);
structure B = Driver(Extent);
fun parse word =
    let val cs=String.explode word
        val normalized=case cs of #"-"::tail => String.implode (#"~"::tail) | _ => word
    in valOf(Int.fromString normalized) end
fun loop () =
    case TextIO.inputLine TextIO.stdIn of
      NONE=>()
    | SOME line =>
      let val input=map parse (String.tokens Char.isSpace line)
          val left=A.run input
          val right=B.run input
      in if left=right then (print(left^"\n");loop()) else raise Fail "representation mismatch"
      end;
val _=loop();


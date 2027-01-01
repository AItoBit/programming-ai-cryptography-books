object Vectors {
  sealed trait Node
  case class Branch(children: Vector[Option[Node]]) extends Node
  case class Leaf(value: Int) extends Node
  case class Snap(root: Option[Node], size: Int)
  val empty: Snap = Snap(None, 0)
  val shifts = List(4, 2, 0)
  def children(n: Option[Node]): Vector[Option[Node]] = n match {
    case Some(Branch(slots)) => slots
    case None => Vector.fill(4)(None)
    case _ => sys.error("branch invariant")
  }
  def write(node: Option[Node], path: List[Int], i: Int, value: Int): (Option[Node],Int) = path match {
    case Nil => (Some(Leaf(value)),node.size)
    case shift::tail =>
      val j=(i >> shift) & 3
      val old=children(node)
      val (changed,copied)=write(old(j),tail,i,value)
      (Some(Branch(old.updated(j,changed))),copied + node.size)
  }
  def get(s: Snap,i: Int): Int = {
    require(i>=0 && i<s.size,"bounds")
    val last=shifts.foldLeft(s.root)((node,shift)=>children(node)((i >> shift) & 3))
    last match {
      case Some(Leaf(value)) => value
      case _ => sys.error("leaf invariant")
    }
  }
  def values(s: Snap): String = (0 until s.size).map(get(s,_)).mkString(";")
  def run(lines: Iterator[String]): Unit = {
    var history=Vector(empty)
    var archive=Vector(empty)
    lines.zipWithIndex.foreach { case (line,n) =>
      val current=history.last
      val fields=line.split(" ")
      var copied=0
      var fresh=0
      var status="ok"
      fields(0) match {
        case "undo" =>
          if (history.size==1) status="empty-history"
          else history=history.dropRight(1)
        case "get" =>
          val i=fields(1).toInt
          if (i<0 || i>=current.size) status="bounds"
          else status="value:"+get(current,i)
        case action @ ("set" | "append") =>
          val append=action=="append"
          val i=if (append) current.size else fields(1).toInt
          val value=fields(if (append) 1 else 2).toInt
          if (append && current.size==64) status="capacity"
          else if (i<0 || (!append && i>=current.size)) status="bounds"
          else {
            val (root,count)=write(current.root,shifts,i,value)
            copied=count
            fresh=4-count
            val changed=Snap(root,current.size+(if (append) 1 else 0))
            history=history :+ changed
            archive=archive :+ changed
          }
        case _ => sys.error("unknown operation")
      }
      val archived=archive.map(values).mkString("|")
      println(s"${n+1},$status,$copied,$fresh,${values(history.last)},$archived")
    }
  }
  def main(args: Array[String]): Unit = {
    var full=empty
    for (i <- 0 until 64) full=Snap(write(full.root,shifts,i,i)._1,i+1)
    val changed=Snap(write(full.root,shifts,0,999)._1,64)
    assert(children(full.root)(1).get eq children(changed.root)(1).get)
    assert(get(full,0)==0 && get(changed,0)==999)
    val file=scala.io.Source.fromFile(args(0),"UTF-8")
    try run(file.getLines()) finally file.close()
  }
}


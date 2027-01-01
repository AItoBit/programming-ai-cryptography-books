import scala.collection.immutable.Queue
import scala.io.Source

object Broker {
  def main(args: Array[String]): Unit = {
    var q = Queue.empty[Int]
    for (line <- Source.stdin.getLines()) {
      val answer = line.split(" ").filter(_.nonEmpty).toList match {
        case "P" :: value :: Nil =>
          number(value) match {
            case Some(n) => q = q.enqueue(n); "OK"
            case None => "ERR"
          }
        case "T" :: Nil =>
          q.dequeueOption match {
            case Some((value, next)) => q = next; s"V $value"
            case None => "EMPTY"
          }
        case "S" :: Nil =>
          if (q.isEmpty) "S" else "S " + q.mkString(",")
        case "R" :: Nil =>
          q = Queue.empty; "OK"
        case "R" :: data :: Nil =>
          val values = data.split(",", -1).map(number)
          if (values.forall(_.isDefined)) { q = Queue.from(values.map(_.get)); "OK" }
          else "ERR"
        case _ => "ERR"
      }
      println(answer)
    }
  }

  def number(text: String): Option[Int] =
    text.toIntOption.filter(n => n >= 0 && n <= 9999)
}

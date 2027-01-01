import scala.collection.mutable
import scala.io.Source

object Window {
  val width = 10L

  def parseNatural(s: String, maximum: Long): Long = {
    require(s.nonEmpty && s.forall(c => c >= '0' && c <= '9'), "decimal token")
    val n = s.toLong
    require(n <= maximum, "numeric bound")
    n
  }

  def record(line: String): Long = {
    val a = line.split(" ", -1)
    require(a.length == 2, "event record")
    val t = parseNatural(a(1), 1000000000L)
    a(0) match {
      case "E" => t
      case "W" => -1L-t
      case _ => throw new IllegalArgumentException("unknown record")
    }
  }

  def replay(lines: Iterator[String], push: Boolean): Unit = {
    val windows = mutable.TreeMap.empty[Long, Long]
    var watermark = 0L
    var accepted = 0L
    var late = 0L
    var activePeak = 0
    var bufferPeak = 0

    def flush(end: Long): Unit = {
      val sealedKeys = windows.keysIterator.takeWhile(_ <= end).toVector
      sealedKeys.foreach { k => println(s"F,$k,${windows.remove(k).get}") }
    }

    def accept(cmd: Long): Unit = {
      if (cmd < 0) {
        val next = -1L-cmd
        require(next >= watermark, "watermark regression")
        watermark = next
        flush(watermark)
      } else {
        val end = (cmd / width + 1) * width
        if (end <= watermark) late += 1
        else {
          accepted += 1
          windows.update(end, windows.getOrElse(end,0L)+1L)
          activePeak = math.max(activePeak,windows.size)
        }
      }
    }

    while (lines.hasNext) {
      val header = lines.next().split(" ", -1)
      require(header.length == 2 && header(0) == "B", "burst header")
      val length = parseNatural(header(1), 1048576L).toInt
      if (push) {
        val queue = new Array[Long](length)
        bufferPeak = math.max(bufferPeak,length)
        for (i <- queue.indices) queue(i) = record(lines.next())
        queue.foreach(accept)
      } else {
        for (_ <- 0 until length) accept(record(lines.next()))
      }
    }
    flush(Long.MaxValue)
    println(s"S,$accepted,$late,$activePeak,$bufferPeak,${8L * bufferPeak}")
  }

  def main(args: Array[String]): Unit = {
    require(args.length == 2 && Set("push","pull").contains(args(0)), "mode and file")
    val src = Source.fromFile(args(1), "UTF-8")
    try replay(src.getLines(), args(0) == "push")
    finally src.close()
  }
}

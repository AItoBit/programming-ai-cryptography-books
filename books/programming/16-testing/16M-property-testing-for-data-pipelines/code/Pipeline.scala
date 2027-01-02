import com.google.gson._
import scala.collection.JavaConverters._

object Pipeline {
  case class Record(key: String, groups: Vector[Vector[Int]])

  def jsonRecord(input: JsonObject): Record = {
    val key = input.get("key").getAsString
    require(key.matches("[a-z]+"))
    val rows = input.getAsJsonArray("groups").iterator().asScala.map { row =>
      row.getAsJsonArray.iterator().asScala.map { atom =>
        val item = atom.getAsJsonPrimitive
        require(item.isNumber && item.getAsString.matches("-?(0|[1-9][0-9]*)"))
        item.getAsString.toInt
      }.toVector
    }.toVector
    Record(key, rows)
  }

  def wire(row: Record): String =
    (Vector(row.key, row.groups.size.toString) ++ row.groups.map(_.mkString(","))).mkString("|")

  def unwire(input: String): Record = {
    val fields = input.split("\\|", -1).toVector
    require(fields.size >= 2 && fields.head.matches("[a-z]+"))
    require(fields(1) == (fields.size - 2).toString)
    Record(fields.head, fields.drop(2).map { field =>
      if (field.isEmpty) Vector.empty else field.split(",", -1).map(_.toInt).toVector
    })
  }

  def json(row: Record): JsonObject = {
    val result = new JsonObject
    result.addProperty("key", row.key)
    val groups = new JsonArray
    row.groups.foreach { members =>
      val group = new JsonArray
      members.foreach(x => group.add(new JsonPrimitive(Integer.valueOf(x))))
      groups.add(group)
    }
    result.add("groups", groups)
    result
  }

  def main(args: Array[String]): Unit = scala.io.Source.stdin.getLines().foreach { line =>
    try {
      val input = jsonRecord(JsonParser.parseString(line).getAsJsonObject)
      val encoded = wire(input)
      require(unwire(encoded) == input)
      val out = new JsonArray
      out.add(json(input))
      out.add(new JsonPrimitive(encoded))
      println(out)
    } catch {
      case scala.util.control.NonFatal(_) => println("null")
    }
  }
}

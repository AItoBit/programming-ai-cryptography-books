//> using scala "3.3.6"
import scala.io.Source

object Planner:
  private val known = Set("stock", "payment", "audit", "notify")
  private val manual = Vector("notify", "payment", "stock")

  private def parse(line: String): (String, Vector[String]) =
    val words = line.trim.split("\\s+").toVector
    require(words.size >= 2 && words.size <= 5, "workflow size")
    val steps = words.tail
    require(steps.forall(known.contains), "unknown effect")
    require(steps.distinct == steps, "duplicate effect")
    require(!steps.contains("notify") ||
      Set("stock", "payment").subsetOf(steps.take(steps.indexOf("notify")).toSet),
      "notification prerequisites")
    (words.head, steps)

  private def plan(steps: Vector[String], boundary: Int, generate: Boolean): Vector[String] =
    require(boundary >= 0 && boundary <= steps.size, "invalid failure boundary")
    val completed = steps.take(boundary)
    if generate then completed.reverse else manual.filter(completed.contains)

  private def runUndo(live: Set[String], commands: Vector[String]): Set[String] =
    commands.foldLeft(live) { (remaining, key) =>
      require(remaining.contains(key), "cannot undo an uncommitted effect")
      remaining - key
    }

  private def refuse(operation: => Any): Unit =
    val refused = try { operation; false } catch { case _: IllegalArgumentException => true }
    assert(refused, "invalid workflow was accepted")

  def main(args: Array[String]): Unit =
    val in = Source.fromFile(args(0))
    val workflows = try in.getLines().map(parse).toVector finally in.close()
    assert(workflows.map(_._1).distinct.size == workflows.size)
    refuse(parse("bad stock stock notify"))
    refuse(parse("bad notify stock payment"))
    refuse(parse("bad stock foreign"))
    refuse(plan(Vector("stock"), -1, true))
    println("workflow,boundary,policy,undo,residual")
    for (name, steps) <- workflows; point <- 0 to steps.size; generated <- Vector(false,true) do
      val commands = plan(steps, point, generated)
      val live = steps.take(point).toSet
      val residual = runUndo(live, commands)
      println(Vector(name, point.toString, if generated then "compiled" else "manual",
        commands.mkString("+"), residual.toVector.sorted.mkString("+")).mkString(","))

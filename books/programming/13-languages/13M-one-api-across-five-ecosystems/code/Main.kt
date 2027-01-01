import java.net.URI
import java.net.http.HttpClient
import java.net.http.HttpRequest
import java.net.http.HttpResponse
import java.time.Instant
import java.time.ZoneId
import java.time.format.DateTimeFormatter
import java.util.concurrent.TimeUnit
import java.util.concurrent.TimeoutException
import kotlin.system.exitProcess

fun stop(code: Int, detail: String): Nothing {
    System.err.println(detail)
    exitProcess(code)
}
fun main(args: Array<String>) {
    if (args.size != 2) stop(64, "Usage")
    val request = HttpRequest.newBuilder(URI.create(args[0])).build()
    val future = HttpClient.newBuilder().build().sendAsync(request, HttpResponse.BodyHandlers.ofString())
    val response = try {
        future.get(args[1].toLong(), TimeUnit.MILLISECONDS)
    } catch (e: TimeoutException) {
        future.cancel(true)
        stop(75, e.javaClass.simpleName)
    } catch (e: Exception) {
        stop(74, e.javaClass.simpleName)
    }
    if (response.statusCode() != 200) stop(69, "HttpStatus " + response.statusCode())
    try {
        val fields = response.body().trimEnd().split('\t')
        require(fields.size == 2)
        val t = Instant.parse(fields[0]).atZone(ZoneId.of(fields[1]))
        println(t.format(DateTimeFormatter.ofPattern("HH:mm")) + "\t" + t.offset.totalSeconds / 60)
    } catch (e: Exception) {
        stop(65, e.javaClass.simpleName)
    }
}

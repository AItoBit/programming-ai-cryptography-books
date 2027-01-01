import java.io.IOException
import java.nio.charset.StandardCharsets
import java.nio.file.Files
import java.nio.file.Path
import java.nio.file.StandardCopyOption
import java.util.concurrent.atomic.AtomicBoolean
import kotlin.system.exitProcess

private val phases = listOf("entry", "input", "staged", "write", "sealed", "rename")
private val validRecord = Regex("[0-9]{1,6}")

private class ImportCancelled(phase: String) : IOException(phase + ": context canceled")

private fun readRecord(reader: java.io.InputStream): String? {
    val line = StringBuilder(8)
    var any = false
    while (true) {
        val byte = reader.read()
        if (byte == -1) {
            if (!any) return null
            break
        }
        if (byte == 10) break
        any = true
        if (line.length < 8) line.append(byte.toChar())
    }
    return line.toString().removeSuffix("\r")
}

fun importFile(source: Path, destination: Path, canceled: AtomicBoolean, notify: (String) -> Unit) {
    fun poll(phase: String) {
        notify(phase)
        if (canceled.get()) throw ImportCancelled(phase)
    }
    poll("entry")
    val input = source.toAbsolutePath().normalize()
    val output = destination.toAbsolutePath().normalize()
    require(input != output) { "input and output paths must differ" }
    require(Files.isRegularFile(input) && Files.size(input) <= (1L shl 20)) {
        "input must be a regular file no larger than 1 MiB"
    }
    var staged: Path? = null
    var originalFailure: Exception? = null
    try {
        Files.newInputStream(input).buffered().use { reader ->
            poll("input")
            val fresh = Files.createTempFile(output.parent, ".import-", "")
            staged = fresh
            poll("staged")
            Files.newBufferedWriter(fresh, StandardCharsets.UTF_8).use { writer ->
                var lineNo = 0
                while (true) {
                    val line = readRecord(reader) ?: break
                    ++lineNo
                    require(validRecord.matches(line)) { "line " + lineNo + ": expected 1 to 6 ASCII digits" }
                    writer.write((2 * line.toInt()).toString())
                    writer.write("\n")
                    writer.flush()
                    poll("write")
                }
            }
        }
        poll("sealed")
        poll("rename")
        Files.move(checkNotNull(staged), output, StandardCopyOption.ATOMIC_MOVE, StandardCopyOption.REPLACE_EXISTING)
        staged = null
    } catch (failure: Exception) {
        originalFailure = failure
        throw failure
    } finally {
        staged?.let {
            try {
                Files.deleteIfExists(it)
            } catch (cleanup: IOException) {
                originalFailure?.addSuppressed(cleanup) ?: throw cleanup
            }
        }
    }
}

fun main(args: Array<String>) {
    if (args.size !in 2..3) {
        System.err.println("usage: importer INPUT OUTPUT [cancellation-phase]")
        exitProcess(2)
    }
    val point = args.getOrNull(2)
    if (point != null && point !in phases) {
        System.err.println("unknown cancellation phase")
        exitProcess(2)
    }
    val canceled = AtomicBoolean(false)
    try {
        importFile(Path.of(args[0]), Path.of(args[1]), canceled) { phase ->
            if (phase == point) canceled.set(true)
        }
    } catch (e: Exception) {
        val message = if (e is java.nio.charset.CharacterCodingException) "read: invalid UTF-8"
                      else e.message ?: e.javaClass.simpleName
        System.err.println(message)
        exitProcess(1)
    }
}

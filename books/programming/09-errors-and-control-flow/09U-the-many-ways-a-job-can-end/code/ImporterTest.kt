import java.nio.file.Files
import java.nio.file.Path
import java.util.concurrent.atomic.AtomicBoolean

private fun run(input: String, cancelAt: String?, expected: String): String? {
    val root = Files.createTempDirectory("importer-fixture-")
    val source = Files.writeString(root.resolve("in.txt"), input)
    val destination = Files.writeString(root.resolve("out.txt"), "old\n")
    try {
        val canceled = AtomicBoolean(false)
        val outcome = runCatching {
            importFile(source, destination, canceled) { phase ->
                if (phase == cancelAt) canceled.set(true)
            }
        }.exceptionOrNull()
        check(Files.readString(destination) == expected)
        check(Files.readString(source) == input)
        Files.list(root).use { check(it.count() == 2L) }
        Files.list(Path.of("/proc/self/fd")).use { list ->
            check(list.map { runCatching { Files.readSymbolicLink(it).toString() }.getOrDefault("") }
                .noneMatch { it.startsWith(root.toString() + "/") })
        }
        return outcome?.message
    } finally {
        Files.deleteIfExists(source)
        Files.deleteIfExists(destination)
        Files.deleteIfExists(root)
    }
}

fun main() {
    val good = "7\r\n03\n999999"
    for (phase in listOf("entry", "input", "staged", "write", "sealed", "rename"))
        check(run(good, phase, "old\n") == phase + ": context canceled")
    check(run(good, null, "14\n6\n1999998\n") == null)
    check(run("", null, "") == null)
    for (bad in listOf("1\n+7\n", "1\n7\r8\n", "1\n1234567\n", "1\n\n"))
        check(run(bad, null, "old\n") == "line 2: expected 1 to 6 ASCII digits")
    println("12 cases; destination, directory residue, input and /proc/self/fd verified")
}

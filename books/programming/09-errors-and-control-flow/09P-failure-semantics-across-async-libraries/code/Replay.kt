import kotlinx.coroutines.*
import java.io.File

private class Failure(message: String) : RuntimeException(message)
private fun kind(error: Throwable): String =
    when (error) {
        is CancellationException -> "cancel"
        is Failure -> checkNotNull(error.message)
        else -> throw error
    }

@OptIn(ExperimentalCoroutinesApi::class)
private suspend fun replay(fields: List<String>): String = supervisorScope {
    val (name, action, policy, ownership) = fields
    val begun = CompletableDeferred<Unit>()
    val release = CompletableDeferred<Unit>()
    val ownerGate = CompletableDeferred<Unit>()
    val ownedReady = CompletableDeferred<Unit>()
    val owned = if (ownership == "detached") launch(start = CoroutineStart.UNDISPATCHED) {
        ownedReady.complete(Unit)
        ownerGate.await()
    } else null
    if (owned != null) ownedReady.await()

    var finalizers = 0
    val child = async {
        begun.complete(Unit)
        try {
            if (policy == "keep") {
                val finalizer = AutoCloseable { throw Failure("cleanup") }
                finalizer.use {
                    release.await()
                    throw Failure("body")
                }
            } else {
                release.await()
                if (action == "fail") throw Failure("body")
            }
        } finally {
            ++finalizers
            if (policy == "replace") throw Failure("cleanup")
        }
    }
    begun.await()
    if (action == "cancel") child.cancel(CancellationException("cancel"))
    else {
        release.complete(Unit)
        if (action == "late") {
            child.await()
            child.cancel()
        }
    }
    var primary = "ok"
    var retained = "-"
    try {
        child.await()
    } catch (error: Throwable) {
        primary = kind(error)
        if (error.suppressed.isNotEmpty()) retained = error.suppressed.joinToString("+") { kind(it) }
    }
    val abandoned = if (owned != null && !owned.isCompleted) 1 else 0
    ownerGate.complete(Unit)
    owned?.join()
    listOf(name, primary, retained, finalizers.toString(), abandoned.toString()).joinToString(",")
}

fun main(args: Array<String>) = runBlocking {
    for (line in File(args.single()).readLines()) {
        println(replay(line.split(Regex("\\s+"))))
    }
}

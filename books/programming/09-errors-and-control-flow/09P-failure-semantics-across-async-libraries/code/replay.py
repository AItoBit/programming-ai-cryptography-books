import asyncio
import sys
from pathlib import Path

class BodyFailure(Exception): pass
class CleanupFailure(Exception): pass

def kind(exc):
    if isinstance(exc, asyncio.CancelledError): return "cancel"
    if isinstance(exc, BodyFailure): return "body"
    if isinstance(exc, CleanupFailure): return "cleanup"
    if isinstance(exc, ExceptionGroup): return "group"
    raise exc

async def run(row):
    name, action, policy, ownership = row
    ready = asyncio.Event()
    release = asyncio.Event()
    owned_ready = asyncio.Event()
    owned_release = asyncio.Event()
    async def owned():
        owned_ready.set()
        await owned_release.wait()
    orphan = asyncio.create_task(owned()) if ownership == "detached" else None
    if orphan is not None:
        await owned_ready.wait()
    finalizers = 0
    async def child():
        nonlocal finalizers
        ready.set()
        try:
            await release.wait()
            if action == "fail":
                raise BodyFailure()
        except BodyFailure as body:
            if policy == "keep":
                raise ExceptionGroup("body and cleanup", [body, CleanupFailure()])
            raise
        finally:
            finalizers += 1
            if policy == "replace":
                raise CleanupFailure()
    job = asyncio.create_task(child())
    await ready.wait()
    if action == "cancel":
        assert job.cancel()
    elif action != "late":
        release.set()
    else:
        release.set()
        await job
        assert not job.cancel()
    primary, retained = "ok", "-"
    try:
        await job
    except (Exception, asyncio.CancelledError) as exc:
        primary = kind(exc)
        if isinstance(exc, ExceptionGroup):
            retained = "+".join(map(kind, exc.exceptions))
        elif exc.__context__:
            retained = kind(exc.__context__)
    abandoned = 0
    if orphan is not None:
        abandoned = int(not orphan.done())
        owned_release.set()
        await orphan
    return f"{name},{primary},{retained},{finalizers},{abandoned}"

async def main():
    for line in Path(sys.argv[1]).read_text().splitlines():
        print(await run(line.split()))

asyncio.run(main())

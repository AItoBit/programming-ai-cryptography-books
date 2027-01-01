import { readFileSync } from "node:fs";

class Failure extends Error {}
function gate() {
  let open;
  const ready = new Promise(resolve => { open = resolve; });
  return { ready, open };
}
async function wait(block, signal) {
  signal.throwIfAborted();
  let abort;
  try {
    await Promise.race([block.ready, new Promise((_, reject) => {
      abort = () => reject(signal.reason);
      signal.addEventListener("abort", abort, {once:true});
    })]);
  } finally {
    signal.removeEventListener("abort", abort);
  }
}
async function replay([name, action, policy, ownership]) {
  const signal = new AbortController();
  const begin = gate(), release = gate(), ownedReady = gate(), ownedRelease = gate();
  let ownedDone = false;
  const owned = ownership === "detached" ? (async () => {
    ownedReady.open();
    await ownedRelease.ready;
    ownedDone = true;
  })() : null;
  if (owned) await ownedReady.ready;
  let finalizers = 0;
  const child = (async () => {
    begin.open();
    try {
      await wait(release, signal.signal);
      if (action === "fail") throw new Failure("body");
    } catch (e) {
      if (policy === "keep")
        throw new AggregateError([e, new Failure("cleanup")], "group");
      throw e;
    } finally {
      ++finalizers;
      if (policy === "replace") throw new Failure("cleanup");
    }
  })();
  await begin.ready;
  if (action === "cancel") signal.abort(new Failure("cancel"));
  else {
    release.open();
    if (action === "late") {
      await child;
      signal.abort(new Failure("cancel"));
    }
  }
  let primary = "ok", retained = "-";
  try {
    await child;
  } catch (e) {
    if (!(e instanceof Failure || e instanceof AggregateError)) throw e;
    primary = e.message;
    if (e instanceof AggregateError) retained = e.errors.map(x => x.message).join("+");
  }
  const abandoned = owned && !ownedDone ? 1 : 0;
  if (owned) {
    ownedRelease.open();
    await owned;
  }
  return [name,primary,retained,finalizers,abandoned].join(",");
}
for (const line of readFileSync(process.argv[2],"utf8").trim().split("\n")) {
  console.log(await replay(line.split(/\s+/)));
}

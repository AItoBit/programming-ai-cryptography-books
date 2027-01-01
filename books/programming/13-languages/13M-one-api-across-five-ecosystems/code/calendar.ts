declare const process: { argv: string[]; exit(code: number): never };
function finish(status: number, error: string): never {
    console.error(error);
    return process.exit(status);
}

async function main() {
    const [, , url, deadline] = process.argv;
    const ms = Number(deadline);
    if (process.argv.length !== 4 || !Number.isInteger(ms) || ms < 1 || ms > 60000) finish(64, "Usage");
    const signal = AbortSignal.timeout(ms);
    let raw: string;
    try {
        const response = await fetch(url, {signal});
        if (response.status !== 200) finish(69, "HttpStatus " + response.status);
        raw = await response.text();
    } catch (error) {
        finish(signal.aborted ? 75 : 74, (error as Error).name);
    }
    try {
        const fields = raw.trimEnd().split("\t");
        if (fields.length !== 2) finish(65, "InvalidCalendarRecord");
        const time = new Intl.DateTimeFormat("en-GB", {timeZone: fields[1], hourCycle: "h23",
            hour: "2-digit", minute: "2-digit", timeZoneName: "longOffset"});
        const parts = new Map(time.formatToParts(new Date(fields[0])).map(p => [p.type, p.value]));
        const name = parts.get("timeZoneName") ?? "";
        const match = /^GMT([+-])(\d{2}):(\d{2})$/.exec(name);
        if (name !== "GMT" && !match) finish(65, "BadOffset");
        const offset = match ? (Number(match[2]) * 60 + Number(match[3])) * (match[1] === "-" ? -1 : 1) : 0;
        console.log(parts.get("hour") + ":" + parts.get("minute") + "\t" + offset);
    } catch (error) {
        finish(65, (error as Error).name);
    }
}
void main();

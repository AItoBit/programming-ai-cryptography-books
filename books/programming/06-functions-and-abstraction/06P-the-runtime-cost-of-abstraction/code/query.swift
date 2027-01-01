import Dispatch
import Glibc

typealias Transform = (UInt64) -> UInt64

func transform(_ value: UInt64) -> UInt64 { 3 &* value &+ 1 }

@inline(never)
func direct(_ data: [UInt64], _ threshold: UInt64) -> UInt64 {
    var result: UInt64 = 0
    for value in data where value < threshold {
        result &+= transform(value)
    }
    return result
}

@inline(never)
func pipeline(_ data: [UInt64], _ threshold: UInt64) -> UInt64 {
    data.lazy.filter { $0 < threshold }.map(transform).reduce(0, &+)
}

@inline(never)
func callback(_ data: [UInt64], _ threshold: UInt64, _ function: Transform) -> UInt64 {
    var result: UInt64 = 0
    for value in data where value < threshold {
        result &+= function(value)
    }
    return result
}

@inline(never)
func choose(_ alternate: Bool) -> Transform {
    if alternate { return { ($0 &+ $0) &+ $0 &+ 1 } }
    return transform
}

@inline(never)
func sumBuffer(_ values: UnsafeBufferPointer<UInt64>) -> UInt64 {
    values.reduce(0, &+)
}

@inline(never)
func gather(_ data: [UInt64], _ threshold: UInt64, _ output: inout [UInt64]) -> UInt64 {
    output.removeAll(keepingCapacity: true)
    for value in data where value < threshold {
        output.append(transform(value))
    }
    return output.withUnsafeBufferPointer(sumBuffer)
}

let args = CommandLine.arguments
let methods = ["direct", "pipeline", "callback", "fresh", "reuse"]
if args.count != 6 || !methods.contains(args[1]) {
    fputs("usage: query METHOD COUNT THRESHOLD SEED SAMPLES\n", stderr)
    exit(2)
}
guard let count = Int(args[2]), 0...2_000_000 ~= count,
      let threshold = UInt64(args[3]), threshold <= 4096,
      var state = UInt64(args[4]), state <= 0xffff_ffff,
      let samples = Int(args[5]), 1...100 ~= samples else {
    fputs("argument outside supported bounds\n", stderr)
    exit(2)
}
let function = choose(state % 2 == 0)
var input: [UInt64] = []
input.reserveCapacity(count)
for _ in 0..<count {
    state = (1_664_525 * state + 1_013_904_223) & 0xffff_ffff
    input.append((state >> 12) & 4095)
}
var reuse: [UInt64] = args[1] == "reuse" ? Array(repeating: 0, count: count) : []
for index in 0..<(samples + 2) {
    let start = DispatchTime.now().uptimeNanoseconds
    let result: UInt64
    switch args[1] {
    case "direct": result = direct(input, threshold)
    case "pipeline": result = pipeline(input, threshold)
    case "callback": result = callback(input, threshold, function)
    case "reuse": result = gather(input, threshold, &reuse)
    default:
        var scratch: [UInt64] = []
        scratch.reserveCapacity(count)
        result = gather(input, threshold, &scratch)
    }
    let elapsed = DispatchTime.now().uptimeNanoseconds - start
    if index >= 2 { print("\(index - 2),\(elapsed),\(result)") }
}

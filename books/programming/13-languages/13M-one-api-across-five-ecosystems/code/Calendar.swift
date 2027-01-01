import Foundation
import FoundationNetworking
import Glibc

func stop(_ code: Int32, _ detail: String) -> Never {
    FileHandle.standardError.write(Data((detail + "\n").utf8))
    exit(code)
}
@main
struct CalendarClient {
    static func main() async {
        let args = CommandLine.arguments
        guard args.count == 3, let url = URL(string: args[1]),
              let milliseconds = UInt64(args[2]), milliseconds <= 60_000 else { stop(64, "Usage") }
        let work = Task { try await URLSession.shared.data(from: url) }
        let alarm = Task {
            do {
                try await Task.sleep(nanoseconds: milliseconds * 1_000_000)
                work.cancel()
            } catch {}
        }
        defer { alarm.cancel() }
        let data: Data
        let response: URLResponse
        do {
            (data, response) = try await work.value
        } catch {
            let e = error as NSError
            stop(e.code == NSURLErrorCancelled || e.code == NSURLErrorTimedOut ? 75 : 74,
                 "\(e.domain):\(e.code)")
        }
        guard let http = response as? HTTPURLResponse else { stop(74, "ResponseType") }
        guard http.statusCode == 200 else { stop(69, "HttpStatus \(http.statusCode)") }
        let fields = String(decoding: data, as: UTF8.self).trimmingCharacters(in: .newlines)
            .split(separator: "\t")
        guard fields.count == 2, let date = ISO8601DateFormatter().date(from: String(fields[0])),
              let zone = TimeZone(identifier: String(fields[1])) else { stop(65, "InvalidCalendarRecord") }
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.timeZone = zone
        formatter.dateFormat = "HH:mm"
        print("\(formatter.string(from: date))\t\(zone.secondsFromGMT(for: date) / 60)")
    }
}

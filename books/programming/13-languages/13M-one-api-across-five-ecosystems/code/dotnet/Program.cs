using System.Globalization;
using System.Net;

static int Stop(int status, string reason) {
    Console.Error.WriteLine(reason);
    return status;
}

if (args.Length != 2 || !int.TryParse(args[1], out int limit) || limit < 1 || limit > 60000)
    return Stop(64, "Usage");
using var cancellation = new CancellationTokenSource(limit);
using var client = new HttpClient();
string response;
try {
    using var res = await client.GetAsync(args[0], cancellation.Token);
    if (res.StatusCode != HttpStatusCode.OK)
        return Stop(69, "HttpStatus " + (int)res.StatusCode);
    response = await res.Content.ReadAsStringAsync(cancellation.Token);
} catch (OperationCanceledException e) {
    return Stop(75, e.GetType().Name);
} catch (HttpRequestException e) {
    return Stop(74, e.GetType().Name);
}
try {
    var fields = response.TrimEnd('\r', '\n').Split('\t');
    if (fields.Length != 2) return Stop(65, "InvalidCalendarRecord");
    var instant = DateTimeOffset.ParseExact(fields[0], "yyyy-MM-dd'T'HH:mm:ss'Z'",
        CultureInfo.InvariantCulture, DateTimeStyles.AssumeUniversal);
    var local = TimeZoneInfo.ConvertTime(instant, TimeZoneInfo.FindSystemTimeZoneById(fields[1]));
    Console.WriteLine(local.ToString("HH:mm", CultureInfo.InvariantCulture) + "\t" + (int)local.Offset.TotalMinutes);
    return 0;
} catch (Exception e) when (e is FormatException || e is TimeZoneNotFoundException || e is InvalidTimeZoneException) {
    return Stop(65, e.GetType().Name);
}

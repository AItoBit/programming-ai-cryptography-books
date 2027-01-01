using System.Globalization;
using System.Text;

const string Journal = ".rename-journal";
const string Stage = ".rename-stage";

static List<(string From, string To)> Parse(string text)
{
    using var reader = new StringReader(text.Replace("\r\n", "\n"));
    if (text.Replace("\r\n", "\n").Contains('\r')) throw new InvalidDataException("bare carriage return");
    var plan = new List<(string, string)>();
    var names = new HashSet<string>(StringComparer.Ordinal);
    while (reader.ReadLine() is { } line)
    {
        string[] pair = line.Split(',');
        if (pair.Length != 2) throw new InvalidDataException("expected source,target");
        foreach (var name in pair)
            if (name.Length is < 1 or > 64 || !char.IsAsciiLetterOrDigit(name[0])
                || !name.All(c => char.IsAsciiLetterOrDigit(c) || ".-_".Contains(c))
                || !names.Add(name))
                throw new InvalidDataException("invalid or reused name");
        plan.Add((pair[0], pair[1]));
        if (plan.Count > 128) throw new InvalidDataException("plan too large");
    }
    if (plan.Count == 0) throw new InvalidDataException("empty plan");
    return plan;
}

static bool Regular(string file)
{
    try
    {
        if ((File.GetAttributes(file) & (FileAttributes.Directory | FileAttributes.ReparsePoint)) != 0)
            throw new InvalidDataException("not a regular file: " + file);
        return true;
    }
    catch (FileNotFoundException)
    {
        return false;
    }
}

static bool[] Decide(string root, List<(string From, string To)> plan, bool start)
{
    bool[] actions = new bool[plan.Count];
    for (int i = 0; i < plan.Count; i++)
    {
        var (from, to) = plan[i];
        bool source = Regular(Path.Combine(root, from));
        bool target = Regular(Path.Combine(root, to));
        if (source && !target) actions[i] = true;
        else if (source || !target || start)
            throw new InvalidDataException("invalid pair state: " + from + "," + to);
    }
    return actions;
}

static bool Apply(string root, string journalPath, List<(string From, string To)> plan, int? stop)
{
    bool[] actions = Decide(root, plan, false);
    int renamed = 0;
    if (stop == 0) return false;
    for (int i = 0; i < plan.Count; i++)
    {
        if (!actions[i]) continue;
        var (from, to) = plan[i];
        File.Move(Path.Combine(root, from), Path.Combine(root, to), overwrite: true);
        if (++renamed == stop) return false;
    }
    File.Delete(journalPath);
    return true;
}

try
{
    if (args.Length < 2) throw new ArgumentException("usage: rename start ROOT PLAN [STOP] | rename resume ROOT");
    string root = args[1];
    var attributes = File.GetAttributes(root);
    if (!attributes.HasFlag(FileAttributes.Directory) || attributes.HasFlag(FileAttributes.ReparsePoint))
        throw new InvalidDataException("root must be a real directory");
    string journal = Path.Combine(root, Journal);
    string stage = Path.Combine(root, Stage);
    var utf8 = new UTF8Encoding(false, true);
    bool finished;
    if (args[0] == "start" && args.Length is 3 or 4)
    {
        int? stop = args.Length == 4 ? int.Parse(args[3], NumberStyles.None, CultureInfo.InvariantCulture) : null;
        if (Regular(journal) || Regular(stage)) throw new InvalidDataException("existing journal or staging file");
        string input = utf8.GetString(File.ReadAllBytes(args[2]));
        var plan = Parse(input);
        if (stop > plan.Count) throw new ArgumentException("stop outside plan");
        Decide(root, plan, true);
        using (var log = new FileStream(stage, FileMode.CreateNew, FileAccess.Write, FileShare.None))
        {
            log.Write(utf8.GetBytes(input));
            log.Flush(true);
        }
        File.Move(stage, journal, overwrite: true);
        finished = Apply(root, journal, plan, stop);
    }
    else if (args[0] == "resume" && args.Length == 2)
    {
        if (Regular(stage)) throw new InvalidDataException("unpublished staging journal requires inspection");
        finished = !Regular(journal) || Apply(root, journal, Parse(utf8.GetString(File.ReadAllBytes(journal))), null);
    }
    else throw new ArgumentException("usage: rename start ROOT PLAN [STOP] | rename resume ROOT");
    if (finished)
    {
        Console.WriteLine("complete");
        return 0;
    }
    Console.Error.WriteLine("injected process stop");
    return 75;
}
catch (Exception error)
{
    Console.Error.WriteLine(error.Message);
    return 1;
}

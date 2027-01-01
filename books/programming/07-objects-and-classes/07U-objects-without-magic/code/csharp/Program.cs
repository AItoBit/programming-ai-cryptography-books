using System.Globalization;
using System.Text;
using System.Text.RegularExpressions;

internal sealed class Editor
{
    private readonly record struct Point
    {
        public int X { get; }
        public int Y { get; }

        public Point(int x, int y)
        {
            if (x is < -1000 or > 1000 || y is < -1000 or > 1000)
                throw new ArgumentException("coordinate outside -1000..1000");
            (X, Y) = (x, y);
        }
    }

    private sealed record Box
    {
        public Point Low { get; }
        public Point High { get; }
        public int Width => High.X - Low.X;
        public int Height => High.Y - Low.Y;

        public Box(Point low, Point high)
        {
            if (low.X >= high.X || low.Y >= high.Y)
                throw new ArgumentException("shape needs positive width and height");
            (Low, High) = (low, high);
        }

        public static Box Between(Point a, Point b) => new(
            new(Math.Min(a.X, b.X), Math.Min(a.Y, b.Y)),
            new(Math.Max(a.X, b.X), Math.Max(a.Y, b.Y)));

        public bool Contains(Point p) =>
            Low.X <= p.X && p.X <= High.X && Low.Y <= p.Y && p.Y <= High.Y;

        public Box Translate(int dx, int dy) => new(
            new(Low.X + dx, Low.Y + dy), new(High.X + dx, High.Y + dy));
    }

    private interface IShape
    {
        long Id { get; }
        Box Box { get; }
        bool Hit(Point p);
        IShape At(Box location);
        string Svg(bool selected);
    }

    private sealed record Rectangle(long Id, Box Box) : IShape
    {
        public bool Hit(Point p) => Box.Contains(p);
        public IShape At(Box location) => new Rectangle(Id, location);
        public string Svg(bool selected) => Invariant(
            $"<rect{Style(Id, selected, "#70a9cf")} x=\"{Box.Low.X}\" y=\"{Box.Low.Y}\" width=\"{Box.Width}\" height=\"{Box.Height}\"/>");
    }

    private sealed record Ellipse(long Id, Box Box) : IShape
    {
        public bool Hit(Point p)
        {
            if (!Box.Contains(p)) return false;
            long w = Box.Width, h = Box.Height;
            long dx = 2L * (p.X - Box.Low.X) - w;
            long dy = 2L * (p.Y - Box.Low.Y) - h;
            return dx*dx*h*h + dy*dy*w*w <= w*w*h*h;
        }

        public IShape At(Box location) => new Ellipse(Id, location);
        public string Svg(bool selected) => Invariant(
            $"<ellipse{Style(Id, selected, "#eab46d")} cx=\"{Half(Box.Low.X + Box.High.X)}\" cy=\"{Half(Box.Low.Y + Box.High.Y)}\" rx=\"{Half(Box.Width)}\" ry=\"{Half(Box.Height)}\"/>");
    }

    private static string Invariant(FormattableString format) => format.ToString(CultureInfo.InvariantCulture);
    private static string Style(long id, bool selected, string fill) => Invariant(
        $" data-id=\"{id}\" fill=\"{fill}\" stroke=\"#27264f\" stroke-width=\"{(selected ? 1 : 0)}\"");
    private static string Half(int doubled) => Invariant(
        $"{(doubled < 0 ? "-" : "")}{Math.Abs(doubled) / 2}{(doubled % 2 == 0 ? "" : ".5")}");

    private sealed record Scene(IReadOnlyList<IShape> Shapes, long Selected)
    {
        public int Hit(Point p)
        {
            for (int i = Shapes.Count - 1; i >= 0; i--)
                if (Shapes[i].Hit(p)) return i;
            return -1;
        }

        public string Render()
        {
            if (Shapes.Count == 0)
                return "<svg xmlns=\"http://www.w3.org/2000/svg\" viewBox=\"0 0 1 1\">\n</svg>";
            int left = 1000, top = 1000, right = -1000, bottom = -1000;
            foreach (var shape in Shapes)
            {
                Box b = shape.Box;
                left = Math.Min(left, b.Low.X); top = Math.Min(top, b.Low.Y);
                right = Math.Max(right, b.High.X); bottom = Math.Max(bottom, b.High.Y);
            }
            var svg = new StringBuilder(Invariant(
                $"<svg xmlns=\"http://www.w3.org/2000/svg\" viewBox=\"{left - 1} {top - 1} {right - left + 2} {bottom - top + 2}\">\n"));
            foreach (var shape in Shapes)
                svg.Append(shape.Svg(shape.Id == Selected)).Append('\n');
            return svg.Append("</svg>").ToString();
        }
    }

    private interface ITool
    {
        void Gesture(Editor editor, Point from, Point to);
    }

    private sealed class Draw(bool rectangle) : ITool
    {
        public void Gesture(Editor editor, Point from, Point to)
        {
            Box box = Box.Between(from, to);
            long id = editor.nextId;
            long successor = checked(id + 1);
            IShape shape = rectangle ? new Rectangle(id, box) : new Ellipse(id, box);
            var shapes = editor.scene.Shapes.Append(shape).ToArray();
            editor.Commit(new Scene(Array.AsReadOnly(shapes), id));
            editor.nextId = successor;
        }
    }

    private sealed class Select : ITool
    {
        public void Gesture(Editor editor, Point from, Point to)
        {
            int index = editor.scene.Hit(from);
            if (from == to)
            {
                long selected = index < 0 ? 0 : editor.scene.Shapes[index].Id;
                editor.scene = editor.scene with { Selected = selected };
            }
            else if (index >= 0)
            {
                var shapes = editor.scene.Shapes.ToArray();
                var shape = shapes[index];
                shapes[index] = shape.At(shape.Box.Translate(to.X - from.X, to.Y - from.Y));
                editor.Commit(new Scene(Array.AsReadOnly(shapes), shape.Id));
            }
        }
    }

    private Scene scene = new(Array.Empty<IShape>(), 0);
    private readonly Stack<Scene> undo = new();
    private ITool tool = new Select();
    private long nextId = 1;

    private void Commit(Scene next)
    {
        undo.Push(scene);
        scene = next;
    }

    private static int Coordinate(string token)
    {
        if (!Regex.IsMatch(token, @"\A[+-]?[0-9]+\z"))
            throw new ArgumentException("expected decimal coordinate");
        return int.Parse(token, NumberStyles.AllowLeadingSign, CultureInfo.InvariantCulture);
    }

    private static void Arity(string[] words, int n)
    {
        if (words.Length != n) throw new ArgumentException("wrong argument count");
    }

    private string? Command(string line)
    {
        line = line.Trim(' ', '\t');
        if (line.Length == 0 || line.StartsWith('#')) return null;
        var words = line.Split([' ', '\t'], StringSplitOptions.RemoveEmptyEntries);
        switch (words[0])
        {
            case "tool":
                Arity(words, 2);
                tool = words[1] switch
                {
                    "rect" => new Draw(true),
                    "ellipse" => new Draw(false),
                    "select" => new Select(),
                    _ => throw new ArgumentException("unknown tool")
                };
                return null;
            case "drag":
                Arity(words, 5);
                tool.Gesture(this, new(Coordinate(words[1]), Coordinate(words[2])),
                                   new(Coordinate(words[3]), Coordinate(words[4])));
                return null;
            case "undo":
                Arity(words, 1);
                if (undo.TryPop(out var previous)) scene = previous;
                return null;
            case "state":
                Arity(words, 1);
                return Invariant($"state {scene.Shapes.Count} {(scene.Selected == 0 ? "-" : scene.Selected.ToString(CultureInfo.InvariantCulture))}");
            case "svg":
                Arity(words, 1);
                return scene.Render();
            default:
                throw new ArgumentException("unknown command");
        }
    }

    public static int Main()
    {
        Console.InputEncoding = new UTF8Encoding(false);
        Console.OutputEncoding = new UTF8Encoding(false);
        var editor = new Editor();
        int number = 0;
        string? line;
        while ((line = Console.ReadLine()) is not null)
        {
            number++;
            try
            {
                var output = editor.Command(line);
                if (output is not null) Console.WriteLine(output);
            }
            catch (Exception error) when (error is ArgumentException or FormatException or OverflowException)
            {
                Console.Error.WriteLine(Invariant($"invalid command on line {number}"));
                return 2;
            }
        }
        return 0;
    }
}

import java.io.BufferedReader;
import java.io.InputStreamReader;
import java.nio.charset.StandardCharsets;
import java.util.ArrayDeque;
import java.util.ArrayList;
import java.util.List;

public final class Editor {
    private record Point(int x, int y) {
        private Point {
            if (x < -1000 || x > 1000 || y < -1000 || y > 1000) {
                throw new IllegalArgumentException("coordinate outside -1000..1000");
            }
        }
    }

    private record Box(Point low, Point high) {
        private Box {
            if (low.x() >= high.x() || low.y() >= high.y()) {
                throw new IllegalArgumentException("shape needs positive width and height");
            }
        }

        static Box between(Point a, Point b) {
            return new Box(new Point(Math.min(a.x(), b.x()), Math.min(a.y(), b.y())),
                           new Point(Math.max(a.x(), b.x()), Math.max(a.y(), b.y())));
        }

        int width() { return high.x() - low.x(); }
        int height() { return high.y() - low.y(); }

        boolean contains(Point p) {
            return low.x() <= p.x() && p.x() <= high.x() &&
                   low.y() <= p.y() && p.y() <= high.y();
        }

        Box translate(int dx, int dy) {
            return new Box(new Point(low.x() + dx, low.y() + dy),
                           new Point(high.x() + dx, high.y() + dy));
        }
    }

    private sealed interface Shape permits Rectangle, Ellipse {
        long id();
        Box box();
        boolean hit(Point p);
        Shape at(Box newBox);
        String svg(boolean selected);
    }

    private record Rectangle(long id, Box box) implements Shape {
        public boolean hit(Point p) { return box.contains(p); }
        public Shape at(Box newBox) { return new Rectangle(id, newBox); }
        public String svg(boolean selected) {
            return "<rect" + style(id, selected, "#70a9cf") +
                " x=\"" + box.low().x() + "\" y=\"" + box.low().y() +
                "\" width=\"" + box.width() + "\" height=\"" + box.height() + "\"/>";
        }
    }

    private record Ellipse(long id, Box box) implements Shape {
        public boolean hit(Point p) {
            if (!box.contains(p)) return false;
            long w = box.width(), h = box.height();
            long dx = 2L * (p.x() - box.low().x()) - w;
            long dy = 2L * (p.y() - box.low().y()) - h;
            return dx*dx*h*h + dy*dy*w*w <= w*w*h*h;
        }
        public Shape at(Box newBox) { return new Ellipse(id, newBox); }
        public String svg(boolean selected) {
            return "<ellipse" + style(id, selected, "#eab46d") +
                " cx=\"" + half(box.low().x() + box.high().x()) +
                "\" cy=\"" + half(box.low().y() + box.high().y()) +
                "\" rx=\"" + half(box.width()) + "\" ry=\"" + half(box.height()) + "\"/>";
        }
    }

    private static String style(long id, boolean selected, String fill) {
        return " data-id=\"" + id + "\" fill=\"" + fill +
               "\" stroke=\"#27264f\" stroke-width=\"" + (selected ? 1 : 0) + "\"";
    }

    private static String half(int x) {
        return (x < 0 ? "-" : "") + Math.abs(x) / 2 + (x % 2 == 0 ? "" : ".5");
    }

    // Shapes in a scene are immutable and the list is in painter's order.
    private record Scene(List<Shape> shapes, long selected) {
        int hit(Point point) {
            for (int i = shapes.size() - 1; i >= 0; i--) {
                if (shapes.get(i).hit(point)) return i;
            }
            return -1;
        }

        String render() {
            if (shapes.isEmpty()) return "<svg xmlns=\"http://www.w3.org/2000/svg\" viewBox=\"0 0 1 1\">\n</svg>";
            int left = 1000, top = 1000, right = -1000, bottom = -1000;
            for (Shape shape : shapes) {
                Box b = shape.box();
                left = Math.min(left, b.low().x()); top = Math.min(top, b.low().y());
                right = Math.max(right, b.high().x()); bottom = Math.max(bottom, b.high().y());
            }
            StringBuilder svg = new StringBuilder("<svg xmlns=\"http://www.w3.org/2000/svg\" viewBox=\"")
                .append(left - 1).append(' ').append(top - 1).append(' ')
                .append(right - left + 2).append(' ').append(bottom - top + 2).append("\">\n");
            for (Shape shape : shapes) svg.append(shape.svg(shape.id() == selected)).append('\n');
            return svg.append("</svg>").toString();
        }
    }

    private interface Tool {
        void gesture(Editor editor, Point from, Point to);
    }

    private enum Draw implements Tool {
        RECT, ELLIPSE;
        public void gesture(Editor editor, Point from, Point to) {
            Box box = Box.between(from, to);
            long id = editor.nextId;
            long successor = Math.addExact(id, 1);
            Shape shape = this == RECT ? new Rectangle(id, box) : new Ellipse(id, box);
            ArrayList<Shape> shapes = new ArrayList<>(editor.scene.shapes());
            shapes.add(shape);
            editor.commit(new Scene(List.copyOf(shapes), id));
            editor.nextId = successor;
        }
    }

    private static final class Select implements Tool {
        public void gesture(Editor editor, Point from, Point to) {
            int index = editor.scene.hit(from);
            if (from.equals(to)) {
                long selection = index < 0 ? 0 : editor.scene.shapes().get(index).id();
                editor.scene = new Scene(editor.scene.shapes(), selection);
            } else if (index >= 0) {
                ArrayList<Shape> shapes = new ArrayList<>(editor.scene.shapes());
                Shape shape = shapes.get(index);
                Shape moved = shape.at(shape.box().translate(to.x() - from.x(), to.y() - from.y()));
                shapes.set(index, moved);
                editor.commit(new Scene(List.copyOf(shapes), shape.id()));
            }
        }
    }

    private Scene scene = new Scene(List.of(), 0);
    private final ArrayDeque<Scene> undo = new ArrayDeque<>();
    private Tool tool = new Select();
    private long nextId = 1;

    private void commit(Scene next) {
        undo.push(scene);
        scene = next;
    }

    private static int coordinate(String token) {
        if (!token.matches("[+-]?[0-9]+")) throw new IllegalArgumentException("expected decimal coordinate");
        return Integer.parseInt(token);
    }

    private static void arity(String[] words, int n) {
        if (words.length != n) throw new IllegalArgumentException("wrong argument count");
    }

    private String command(String line) {
        String clean = line.replaceAll("^[ \\t]+|[ \\t]+$", "");
        if (clean.isEmpty() || clean.startsWith("#")) return null;
        String[] words = clean.split("[ \\t]+");
        return switch (words[0]) {
            case "tool" -> {
                arity(words, 2);
                tool = switch (words[1]) {
                    case "rect" -> Draw.RECT;
                    case "ellipse" -> Draw.ELLIPSE;
                    case "select" -> new Select();
                    default -> throw new IllegalArgumentException("unknown tool");
                };
                yield null;
            }
            case "drag" -> {
                arity(words, 5);
                tool.gesture(this, new Point(coordinate(words[1]), coordinate(words[2])),
                                   new Point(coordinate(words[3]), coordinate(words[4])));
                yield null;
            }
            case "undo" -> {
                arity(words, 1);
                if (!undo.isEmpty()) scene = undo.pop();
                yield null;
            }
            case "state" -> {
                arity(words, 1);
                yield "state " + scene.shapes().size() + " " + (scene.selected() == 0 ? "-" : scene.selected());
            }
            case "svg" -> {
                arity(words, 1);
                yield scene.render();
            }
            default -> throw new IllegalArgumentException("unknown command");
        };
    }

    public static void main(String[] args) throws java.io.IOException {
        Editor editor = new Editor();
        try (var reader = new BufferedReader(new InputStreamReader(System.in, StandardCharsets.UTF_8))) {
            String line;
            int number = 0;
            while ((line = reader.readLine()) != null) {
                number++;
                try {
                    String output = editor.command(line);
                    if (output != null) System.out.println(output);
                } catch (IllegalArgumentException | ArithmeticException error) {
                    System.err.println("invalid command on line " + number);
                    System.exit(2);
                }
            }
        }
    }
}

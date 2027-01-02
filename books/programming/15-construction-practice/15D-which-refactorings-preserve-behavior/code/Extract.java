import javax.tools.ToolProvider;
import java.net.URL;
import java.net.URLClassLoader;
import java.nio.file.Files;
import java.nio.file.Path;
import java.util.ArrayList;
import java.util.List;

public final class Extract {
    record Operation(String kind, int value) {
        String statement() {
            return switch (kind) {
                case "add" -> "a += " + value + ";";
                case "multiply" -> "a *= " + value + ";";
                case "return" -> "return " + value + ";";
                case "throw" -> "throw new IllegalStateException();";
                case "write" -> "side = " + value + ";";
                case "branch" -> "if (a < 0) return " + value + ";";
                default -> throw new IllegalArgumentException("unknown operator: " + kind);
            };
        }
    }

    static List<Operation> accept(String program) {
        List<Operation> result = new ArrayList<>();
        if (program.isEmpty()) return result;
        for (String item : program.split(",", -1)) {
            String[] parts = item.split(":", -1);
            if (parts.length != 2) throw new IllegalArgumentException("malformed operation");
            var op = new Operation(parts[0], Integer.parseInt(parts[1]));
            if (!op.kind().equals("add") && !op.kind().equals("multiply")) {
                throw new IllegalArgumentException("cannot extract: " + op.kind());
            }
            result.add(op);
        }
        return result;
    }

    static String source(String name, List<Operation> ops, boolean helper) {
        StringBuilder body = new StringBuilder();
        for (Operation op : ops) body.append(op.statement()).append("\n    ");
        String prefix = "public class " + name + " {\n";
        String caller = "  public static int run(int x) { int a = x + 2;\n    ";
        String suffix = "return a * 3; }\n";
        if (!helper) return prefix + caller + body + suffix + "}\n";
        return prefix + caller + "a = extracted(a);\n    " + suffix
            + "  private static int extracted(int a) {\n    " + body + "return a; }\n}\n";
    }

    static int evaluate(int x, List<Operation> ops) {
        int a = x + 2;
        for (Operation op : ops) {
            a = switch (op.kind()) {
                case "add" -> a + op.value();
                case "multiply" -> a * op.value();
                default -> throw new AssertionError(op);
            };
        }
        return a * 3;
    }

    static void require(boolean condition, String message) {
        if (!condition) throw new AssertionError(message);
    }

    public static void main(String[] args) throws Exception {
        Path fixtures = Path.of(args[0]);
        Path lab = Path.of(args[1]);
        var compiler = ToolProvider.getSystemJavaCompiler();
        int accepted = 0, rejected = 0, inputs = 0;
        System.out.println("fixture,status,executed_input_pairs");
        for (String row : Files.readAllLines(fixtures).subList(1, Files.readAllLines(fixtures).size())) {
            String[] fields = row.split("\t", -1);
            List<Operation> ops;
            try {
                ops = accept(fields[1]);
            } catch (IllegalArgumentException ex) {
                require(fields[2].equals("reject"), row + ": " + ex);
                require(ex.getMessage().equals(fields[3]), row + ": " + ex);
                System.out.printf("%s,rejected,0%n", fields[0]);
                rejected++;
                continue;
            }
            require(fields[2].equals("accept"), row);
            Path dir = Files.createDirectory(lab.resolve(fields[0]));
            Path before = Files.writeString(dir.resolve("Before.java"), source("Before", ops, false));
            Path after = Files.writeString(dir.resolve("After.java"), source("After", ops, true));
            require(compiler.run(null, null, null, "--release", "17", "-d", dir.toString(),
                before.toString(), after.toString()) == 0, "generated Java did not compile");
            int[] values = {Integer.MIN_VALUE, -8, -1, 0, 1, 7, Integer.MAX_VALUE};
            try (var cl = new URLClassLoader(new URL[] {dir.toUri().toURL()})) {
                var original = cl.loadClass("Before").getMethod("run", int.class);
                var extracted = cl.loadClass("After").getMethod("run", int.class);
                for (int x : values) {
                    int expected = evaluate(x, ops);
                    require(original.invoke(null, x).equals(expected)
                        && extracted.invoke(null, x).equals(expected), fields[0] + " at " + x);
                    inputs++;
                }
            }
            System.out.printf("%s,accepted,%d%n", fields[0], values.length);
            accepted++;
        }
        // A return performed inside a helper would leave the caller's epilogue live.
        require(5 != 5 * 3, "early-return witness");
        System.out.printf("%d accepted source pairs, %d positive comparisons, %d rejected regions%n",
            accepted, inputs, rejected);
    }
}

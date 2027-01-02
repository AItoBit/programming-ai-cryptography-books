import java.io.BufferedReader;
import java.nio.charset.StandardCharsets;
import java.nio.file.Files;
import java.nio.file.Path;
import java.util.Set;
import java.util.logging.Handler;
import java.util.logging.LogRecord;
import java.util.logging.Logger;

public final class Redact {
    private static final Set<String> EVENTS = Set.of("start", "validate", "throttle");
    private static final Set<String> CODES = Set.of("retry", "invalid", "limit");

    public static void main(String[] args) throws Exception {
        if (args.length != 2 || !Set.of("minimal", "review").contains(args[0])) System.exit(2);
        Logger logger = Logger.getLogger("structured");
        logger.setUseParentHandlers(false);
        logger.addHandler(new Handler() {
            @Override public void publish(LogRecord record) { System.out.println(record.getMessage()); }
            @Override public void flush() { System.out.flush(); }
            @Override public void close() { flush(); }
        });
        try (BufferedReader stream = Files.newBufferedReader(Path.of(args[1]), StandardCharsets.UTF_8)) {
            String header = stream.readLine();
            if (header == null || !header.startsWith("id\t")) System.exit(2);
            for (String line; (line = stream.readLine()) != null; ) {
                String[] f = line.split("\t", -1);
                if (f.length != 6 || !f[0].matches("case-[0-9]{2}") || !EVENTS.contains(f[1])) System.exit(2);
                StringBuilder data = new StringBuilder("{\"case\":\"").append(f[0]).append("\",\"event\":\"").append(f[1]).append('"');
                if (args[0].equals("review")) {
                    if (CODES.contains(f[2])) data.append(",\"diagnostic\":\"").append(f[2]).append('"');
                    if (f[3].matches("trace-[0-9]{3}")) data.append(",\"correlation\":\"").append(f[3]).append('"');
                }
                logger.info(data.append('}').toString());
            }
        }
    }
}

import java.io.BufferedWriter;
import java.nio.file.Files;
import java.nio.file.Path;

public final class Bench {
    static long work(long x) {
        for (int i = 0; i < 96; i++) x = (17 * x + 23) % 1_000_003;
        return x;
    }

    public static void main(String[] args) throws Exception {
        if (args.length != 5) throw new IllegalArgumentException("expected input warmup period spans latency");
        String[] input = Files.readString(Path.of(args[0])).strip().split("\\s+");
        int warm = Integer.parseInt(args[1]);
        int period = Integer.parseInt(args[2]);
        if (warm < 0 || warm >= input.length || period < 0) throw new IllegalArgumentException("invalid options");
        long[] values = new long[input.length];
        for (int i = 0; i < input.length; i++) {
            values[i] = Long.parseLong(input[i]);
            if (values[i] < 0 || values[i] >= 1_000_003) throw new IllegalArgumentException("invalid payload");
        }
        long warmSum = 0;
        for (int i = 0; i < warm; i++) warmSum += work(values[i]);
        long[] lat = new long[values.length - warm];
        long sum = 0;
        try (BufferedWriter spans = Files.newBufferedWriter(Path.of(args[3]))) {
            long origin = System.nanoTime();
            for (int i = 0; i < lat.length; i++) {
                long start = System.nanoTime() - origin;
                sum += work(values[i + warm]);
                if (period != 0 && i % period == 0) {
                    long end = System.nanoTime() - origin;
                    spans.write(i + "," + start + "," + end);
                    spans.newLine();
                }
                lat[i] = System.nanoTime() - origin - start;
            }
        }
        try (BufferedWriter out = Files.newBufferedWriter(Path.of(args[4]))) {
            for (long duration : lat) {
                out.write(Long.toString(duration));
                out.newLine();
            }
        }
        System.out.println(warmSum + "," + sum);
    }
}

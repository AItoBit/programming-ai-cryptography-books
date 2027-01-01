import java.lang.management.ManagementFactory;
import java.util.Arrays;

public final class Lifetime {
    private static int bound(String text, int low, int high) {
        int value = Integer.parseInt(text);
        if (value < low || value > high) throw new IllegalArgumentException("dimension out of range");
        return value;
    }

    public static void main(String[] args) throws java.io.IOException {
        if (args.length != 4) throw new IllegalArgumentException("slots width warmup measured");
        int slots = bound(args[0], 1, 1024);
        int width = bound(args[1], 1, 65536);
        int warmup = bound(args[2], 0, 100000);
        int measured = bound(args[3], 1, 100000);
        byte[][] ring = new byte[slots][];
        long[] sample = new long[measured];

        for (int i = 0; i < warmup; i++) {
            byte[] payload = new byte[width];
            Arrays.fill(payload, (byte) (i % 251));
            ring[i % slots] = payload;
        }

        var clock = ManagementFactory.getRuntimeMXBean();
        long startMs = clock.getUptime();
        for (int k = 0; k < measured; k++) {
            int i = warmup + k;
            long start = System.nanoTime();
            byte[] payload = new byte[width];
            Arrays.fill(payload, (byte) (i % 251));
            ring[i % slots] = payload;
            sample[k] = System.nanoTime() - start;
        }
        long endMs = clock.getUptime();

        long live = 0;
        long checksum = 0;
        for (byte[] payload : ring) {
            if (payload == null) continue;
            live += payload.length;
            for (byte item : payload) checksum += Byte.toUnsignedInt(item);
        }
        System.out.printf("ready,%d,%d,%d,%d%n", live, checksum, startMs, endMs);
        System.out.flush();
        if (System.in.read() != '\n') throw new IllegalStateException("gate closed without newline");
        java.lang.ref.Reference.reachabilityFence(ring);
        for (long ns : sample) System.out.println("sample," + ns);
    }
}

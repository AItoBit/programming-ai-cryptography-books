import java.io.BufferedReader;
import java.io.InputStreamReader;
import java.nio.charset.StandardCharsets;
import java.math.BigDecimal;
import java.math.RoundingMode;
import java.util.regex.Pattern;

public final class Ledger {
    private static final Pattern WIRE =
        Pattern.compile("([0-9]{4})([+-])([0-9]{6})([0-9]{5})([A-Z0-9 ]{0,6})");

    static String calculate(String wire) {
        var match = WIRE.matcher(wire.replaceFirst(" +$", ""));
        if (!match.matches()) return "reject";
        int basis = Integer.parseInt(match.group(4));
        if (basis > 10_000) return "reject";
        long magnitude = Integer.parseInt(match.group(3));
        if (match.group(2).equals("-")) magnitude = -magnitude;
        long charge = BigDecimal.valueOf(magnitude).multiply(BigDecimal.valueOf(basis, 4))
            .setScale(0, RoundingMode.HALF_UP).longValueExact();
        return "ok|" + match.group(1) + "|" + charge + "|" + match.group(5);
    }

    public static void main(String[] args) throws Exception {
        try (var input = new BufferedReader(new InputStreamReader(System.in, StandardCharsets.US_ASCII))) {
            for (String line; (line = input.readLine()) != null && !line.equals("END"); ) {
                System.out.println(calculate(line));
            }
        }
    }
}

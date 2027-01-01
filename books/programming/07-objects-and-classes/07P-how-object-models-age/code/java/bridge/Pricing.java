public final class Pricing {
    private Pricing() {}

    public static int quote(int cents, int percent) {
        return quote(cents, percent, "floor");
    }

    public static int quote(int cents, int percent, String rounding) {
        if (cents < 0 || cents > 1_000_000 || percent < 0 || percent > 100) {
            throw new IllegalArgumentException("amount or percentage exceeds contract");
        }
        int scaled = cents * (100 - percent);
        return switch (rounding) {
            case "floor" -> scaled / 100;
            case "ceil" -> (scaled + 99) / 100;
            default -> throw new IllegalArgumentException("unknown rounding policy");
        };
    }
}

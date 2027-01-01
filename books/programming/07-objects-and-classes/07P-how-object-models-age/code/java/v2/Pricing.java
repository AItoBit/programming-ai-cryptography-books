public final class Pricing {
    private Pricing() {}

    public static int quote(int cents, int percent) {
        if (cents < 0 || cents > 1_000_000 || percent < 0 || percent > 100) {
            throw new IllegalArgumentException("amount or percentage exceeds contract");
        }
        return (cents * (100 - percent) + 99) / 100;
    }
}

public final class OldClient {
    private OldClient() {}

    public static void main(String[] args) {
        try {
            System.out.println(Pricing.quote(Integer.parseInt(args[0]), Integer.parseInt(args[1])));
        } catch (IllegalArgumentException error) {
            System.out.println("domain-error");
        }
    }
}

public final class NewClient {
    private NewClient() {}

    public static void main(String[] args) {
        try {
            System.out.println(Pricing.quote(Integer.parseInt(args[0]), Integer.parseInt(args[1]), args[2]));
        } catch (IllegalArgumentException error) {
            System.out.println("domain-error");
        }
    }
}

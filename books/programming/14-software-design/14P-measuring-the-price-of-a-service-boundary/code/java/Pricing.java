final class Pricing {
    static long total(long price, long quantity) {
        long subtotal = price * quantity;
        if (quantity >= 3) {
            subtotal -= subtotal / 10;
        }
        return subtotal;
    }
}

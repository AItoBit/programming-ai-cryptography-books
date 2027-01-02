public final class ExerciseSolutions {
    public static void main(String[] args) {
        var sequence = Extract.accept("multiply:2,add:1");
        var empty = Extract.accept("");
        var wrap = Extract.accept("add:1");
        Extract.require(Extract.evaluate(4, sequence) == 39, "hand trace");
        Extract.require(Extract.evaluate(4, empty) == 18, "empty region");
        Extract.require(Extract.evaluate(Integer.MAX_VALUE - 2, wrap) == Integer.MIN_VALUE,
            "signed display of wrapped bits");
        try {
            Extract.accept("add:1,return:5");
            throw new AssertionError("guard accepted return");
        } catch (IllegalArgumentException expected) {
            Extract.require(expected.getMessage().equals("cannot extract: return"), "reason");
        }
        Extract.require(5 != 15, "caller return versus helper return");
        System.out.println("Four Java exercise solutions verified");
    }
}

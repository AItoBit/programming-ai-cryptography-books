import java.io.BufferedReader;
import java.io.InputStreamReader;

public class MutationLab {
    static boolean leap(int year, String mutant) {
        boolean by4 = year % 4 == 0;
        boolean by100 = year % 100 == 0;
        boolean by400 = year % 400 == 0;
        return switch (mutant) {
            case "century" -> by4;
            case "cal-eq" -> (!by100 || by400) && by4;
            default -> by4 && (!by100 || by400);
        };
    }

    static int days(int year, int month, String mutant) {
        return switch (month) {
            case 2 -> leap(year, "") ? 29 : 28;
            case 4 -> mutant.equals("april") ? 31 : 30;
            case 6, 9, 11 -> 30;
            default -> 31;
        };
    }

    static int ordinal(int year, int month, int day, String mutant) {
        int result = mutant.equals("zero-day") ? day - 1 : day;
        for (int m = 1; m < month; m++) result += days(year, m, "");
        return result;
    }

    static int runs(String input, String mutant) {
        int count = input.isEmpty() || mutant.equals("missing-head") ? 0 : 1;
        for (int i = 1; i < input.length(); i++) {
            if (input.charAt(i) != input.charAt(i - 1)) count++;
        }
        return mutant.equals("text-eq") ? count + 0 : count;
    }

    static int longest(String input, String mutant) {
        int best = 0;
        for (int start = 0; start < input.length(); ) {
            int next = start + 1;
            while (next < input.length() && input.charAt(next) == input.charAt(start)) next++;
            if (next < input.length() || !mutant.equals("forget-tail")) {
                best = Math.max(best, next - start);
            }
            start = next;
        }
        return best;
    }

    static int countA(String input, String mutant) {
        int count = 0;
        int bound = input.length() - (mutant.equals("short-count") ? 1 : 0);
        for (int i = 0; i < bound; i++) if (input.charAt(i) == 'a') count++;
        return count;
    }

    static int apply(String[] input, String mutant) {
        return switch (input[0]) {
            case "leap" -> leap(Integer.parseInt(input[1]), mutant) ? 1 : 0;
            case "days" -> days(Integer.parseInt(input[1]), Integer.parseInt(input[2]), mutant);
            case "ordinal" -> ordinal(Integer.parseInt(input[1]), Integer.parseInt(input[2]),
                                     Integer.parseInt(input[3]), mutant);
            case "runs" -> runs(input[1], mutant);
            case "longest" -> longest(input[1], mutant);
            case "count-a" -> countA(input[1], mutant);
            default -> throw new IllegalArgumentException(input[0]);
        };
    }

    public static void main(String[] args) throws Exception {
        var reader = new BufferedReader(new InputStreamReader(System.in));
        for (String line; (line = reader.readLine()) != null; ) {
            String[] input = line.split("\\|", -1);
            String[] mutants = switch (input[0]) {
                case "leap", "days", "ordinal" -> new String[]{"century", "cal-eq", "april", "zero-day"};
                default -> new String[]{"missing-head", "text-eq", "forget-tail", "short-count"};
            };
            var output = new StringBuilder().append(apply(input, ""));
            for (String mutant : mutants) output.append(',').append(apply(input, mutant));
            System.out.println(output);
        }
    }
}

public class After {
  public static int run(int x) { int a = x + 2;
    a = extracted(a);
    return a * 3; }
  private static int extracted(int a) {
    a *= 2;
    a += 1;
    return a; }
}

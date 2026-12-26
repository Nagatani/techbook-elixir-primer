import java.util.ArrayList;
import java.util.List;

public class Immutability {
    public static void main(String[] args) {
        List<String> original = new ArrayList<>(List.of("Java", "Kotlin"));
        List<String> shared = original; // 同じリストを指す
        shared.add("Elixir");
        System.out.println("original: " + original);

        int total = 0;
        for (int n : List.of(1, 2, 3)) {
            total += n; // 外側の変数を書き換える
        }
        System.out.println("total: " + total);
    }
}

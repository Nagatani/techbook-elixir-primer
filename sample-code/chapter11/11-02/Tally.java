class Tally {
    int total = 0;
    final Map<String, Integer> votes = new HashMap<>();

    void add(String option) {
        total++;
        // 合計を増やしたあとで、失敗に気づく
        if (option.isBlank())
            throw new IllegalArgumentException("空の票");
        votes.merge(option, 1, Integer::sum);
    }
}

void main() {
    var tally = new Tally();
    for (var option : List.of("寿司", "", "カレー")) {
        try {
            tally.add(option);
        } catch (IllegalArgumentException e) {
            IO.println("記録して続ける: " + e.getMessage());
        }
    }
    int sum = tally.votes.values().stream().mapToInt(n -> n).sum();
    IO.println("合計 " + tally.total + "、内訳を足すと " + sum);
}

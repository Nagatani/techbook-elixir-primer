void main() {
    var options = List.of("カレー", "寿司", "そば");
    var votes = List.of("寿司", "カレー", "寿司");

    // 0票で初期化してから、1票ずつ数える
    var counts = new HashMap<String, Integer>();
    for (var option : options) counts.put(option, 0);
    for (var vote : votes) counts.put(vote, counts.get(vote) + 1);

    var sorted = new ArrayList<>(options);
    sorted.sort((a, b) -> counts.get(b) - counts.get(a));
    for (var option : sorted) {
        IO.println(option + ": " + counts.get(option) + "票");
    }
}

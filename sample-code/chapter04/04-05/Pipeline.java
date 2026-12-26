void main() {
    String text = "  寿司, カレー ,寿司,, ラーメン ";

    List<String> options = Arrays.stream(text.split(","))
            .map(String::trim)
            .filter(s -> !s.isEmpty())
            .distinct()
            .toList();

    IO.println(options);
}

record PollForm(String title, List<String> options) {
    // 誤りを集めて返す。空なら、保存してよい
    Map<String, String> errors() {
        var errors = new LinkedHashMap<String, String>();
        if (title.isBlank()) errors.put("title", "を入力してください");
        if (options.size() < 2) errors.put("options", "は2つ以上必要です");
        return errors;
    }
}

void main() {
    IO.println(new PollForm("", List.of("カレー")).errors());
    IO.println(new PollForm("昼食", List.of("カレー", "寿司")).errors());
}

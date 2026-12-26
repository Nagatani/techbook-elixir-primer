// 数えるだけのつもりのメソッドが、渡されたリストを書き換えている
int countWithDefault(List<String> options) {
    options.add("その他");
    return options.size();
}

void main() {
    var options = new ArrayList<>(List.of("カレー", "寿司"));
    IO.println("数: " + countWithDefault(options));
    IO.println("呼び出したあと: " + options);
}

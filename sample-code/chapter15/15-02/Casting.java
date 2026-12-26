// どんな値でも入る型から、使うときに取り出す
int total(Map<String, Object> data) {
    return (Integer) data.get("寿司") + (Integer) data.get("カレー");
}

void main() {
    IO.println(total(Map.of("寿司", 3, "カレー", 1)));
    try {
        total(Map.of("寿司", "3", "カレー", 1));
    } catch (ClassCastException e) {
        IO.println("失敗: ClassCastException");
    }
}

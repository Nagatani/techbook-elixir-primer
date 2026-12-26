// 届くのは、比べたあとの結果だけ
void check(boolean ok) {
    IO.println(ok ? "成功" : "失敗: 理由はわからない");
}

// 比べる前の値を、2つに分けて渡してもらう
void checkEquals(Object left, Object right) {
    if (Objects.equals(left, right)) IO.println("成功");
    else IO.println("失敗: 左は" + left + "、右は" + right);
}

void main() {
    var votes = Map.of("花子", "寿司");
    check(votes.size() == 2);
    checkEquals(votes.size(), 2);
}

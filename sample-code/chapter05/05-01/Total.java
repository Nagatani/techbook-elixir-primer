void main() {
    int[] votes = {12, 30, 7};
    int total = 0;

    for (int n : votes) {
        total = total + n;
    }
    IO.println("合計: " + total);
}

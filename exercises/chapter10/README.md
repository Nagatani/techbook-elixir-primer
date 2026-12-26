# 第10章 GenServerで状態を持つ - 演習課題

## 基礎課題

1. 買い物かごをGenServerで作り、追加・削除・一覧の操作を用意する
2. `handle_info/2`と`Process.send_after/3`で、一定時間ごとに状態を表示する

## 発展課題

1. 処理に1秒かかる`handle_call/3`へ同時に10件の依頼を送り、何が起きるかを説明する

## 基礎ドリル

[基礎ドリル](../drills/README.md)の10番で、GenServerを穴埋めで確かめられます。

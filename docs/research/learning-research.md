# 教え方の調査：論文と講座の記録から

「何でつまずくか」を個人の感想だけに頼らず確かめるため、プログラミング教育と並行処理の研究を調べました。**Java経験者がElixirを学ぶ過程を直接調べた研究は、見つかりませんでした。** 近い分野の結果から、本書に使えることを取り出しています。

## 本書への提案

| 提案 | 根拠 |
|---|---|
| 「今までの知識は忘れて」と書かない。知っている不便から始め、新しい道具につなげる | Petricek |
| 監視ツリーは、完成した例を見せてから、変える課題を出す。いきなり自作させない | Adams |
| 課題に、目安の時間と「できた」の基準を書く | Adams |
| 9章で「データ競合がなくても、順番の競合は起こる」と明言する | Torres Lopezほか、Traversaroほか |
| 並行処理の不具合を、4つの型に分けて見せる | Torres Lopezほか |
| VMの動きを表す1枚の図を決め、全章で同じ図を使う | 想定機械の研究 |

## 1. 経験者に関数型を教える

[Teaching Functional Programming to Professional .NET Developers](https://tomasp.net/academic/drafts/fsharp-teaching/fsharp-teaching.pdf)（Tomas Petricek）は、C#の経験者にF#を教えた記録です。著者の経験にもとづく報告で、効果を比べる実験ではありません。

- 学生は新しい原則を受け入れやすいが、別の考え方に慣れた職業プログラマーには負担が大きい、と述べている
- 「以前学んだことを忘れて」とは言わず、よく知っている言葉で説明することを勧めている
- 変わらない値の利点は、オブジェクト指向で起こしやすい間違いから説明する。共有したオブジェクトを書き換えてしまう例から始めると、納得されやすいという

教材1がこの順番です。本では、コードはElixirだけにする方針なので、Javaで起こる問題は文章で短く思い出してもらいます。

## 2. Erlangの公開講座で起きたこと

[Teaching Erlang through the Internet](https://arxiv.org/pdf/1805.05127)（Adams）は、ケント大学がFutureLearnで開いた、2つの無料講座の報告です。

| 講座 | 受講者 | すべてのテストと半分以上の項目を終えた人 |
|---|---|---|
| 関数型プログラミング | 3,858人 | 374人（10%） |
| 並行プログラミング | 1,117人 | 40人（4%） |

- FutureLearnの平均は21%だった。著者は、課題の量が人を遠ざけた可能性を挙げている
- 並行処理の講座では、例を十分に見せる前に、監視プロセスを自分で作る課題を出した。受講者からは「何を求められているかわからない」という不満が出た
- 関数型の講座も時間はかかったが、進んでいる手応えがあり、好意的に受け止められた

差の原因が課題の形だけとは言い切れません。それでも、監視ツリーの教え方を考える材料になります。QuickPollを7段階に分け、各段階に「足りないもの」を書いたのは、この結果を踏まえたものです。

## 3. アクターで起こる不具合の分類

[A Study of Concurrency Bugs and Advanced Development Support for Actor-based Programs](https://arxiv.org/pdf/1706.07372)（Torres Lopezほか）は、アクターで書いたプログラムの不具合を、文献から分類しています。状態を直接共有しないので、メモリ上のデータ競合は起こりません。代わりに、次の問題が残ります。

| 分類 | 何が起こるか | Elixirでの例 | 教材 |
|---|---|---|---|
| 進まなくなる（デッドロック） | 来ない手紙を待ち続ける | GenServerどうしが互いに`call`する | 16 |
| 進んでいるように見えて進まない（ライブロック） | 動いてはいるが、全体が先に進まない | 同じ理由で落ち、再起動を繰り返す（分類をElixirに当てはめた本書の解釈） | 7 |
| 順番の誤り | 想定していない順に手紙が届く | 準備の終わりを待たずに依頼を送る | |
| 悪い割り込み | 続けて処理すべき2通の間に、別の手紙が入る | 読み取りと書き込みを分ける | 4、16 |
| 見えている値の食い違い | プロセスごとに、古い値や違う値を見る | `call`で受け取った結果を、最新だと思って使い続ける | |

[“Hear” and “Play” Students Misconceptions on Concurrent Programming using Sonic Pi](https://files.eric.ed.gov/fulltext/EJ1443786.pdf)（Traversaroほか、2024年、参加者184人）では、「データ競合がなければ競合状態も起こらない」という誤解が、議論の中で見つかりました。Erlang VMにはまさに「データ競合はないが、競合状態はある」ので、同じ誤解が起こりやすいと考えられます。

## 4. 頭の中の「想定機械」

想定機械（notional machine）は、プログラムがどう動くかを考えるための、単純にした機械の姿です。実物の細部とは違っても、つじつまが合っていることが大切とされます（[Notional Machines in Computing Educationに関する論文](https://kclpure.kcl.ac.uk/ws/files/134584419/notional_machines.pdf)）。

Javaの経験者は「ヒープ上のオブジェクトを参照がつなぐ」という姿を持っています。これを次の姿に置き換えることが、本書の役目だと言えます。

1. 値は変わらない。名前は値に貼る札である
2. プロセスは、自分の値と郵便受けを持つ小さな部屋である
3. 部屋の間でやり取りできるのは、写しを入れた手紙だけである
4. 部屋が壊れると、つながった部屋と見張り役に知らせが届く

例外（大きなバイナリの共有、ETSなど）は、この姿に慣れてから[vm-guide.md](vm-guide.md)の内容で補います。

## 確認できなかったもの

- [Programming with Concurrency: Threads, Actors, and Coroutines](https://tcpp.cs.gsu.edu/curriculum/sites/default/files/Programming%20with%20Concurrency%20-%20threads%20actors%20and%20coroutines.pdf): 自動アクセスが拒否された。検索結果の要約では、送信を「すぐに戻る関数の呼び出し」と誤解する学生が多かったという。本に使う前に、原文の確認が必要
- [A Student's View of Concurrency](https://researchportal.helsinki.fi/en/publications/a-students-view-of-concurrency-a-study-of-common-mistakes-in-intr/)（Strömbäckほか、2019年）: 要約だけを確認した。216人の解答を分析し、原因を見抜けても、直せたのは約半数だったとされる

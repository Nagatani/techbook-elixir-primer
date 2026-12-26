# 文献一覧

2026-12-26に、各ページを開いて内容を確認しました。開けなかったものは最後に分けています。

## 使い方の決まり

本書は販売する可能性があるため、文献の文章、図、コードは写さず、理解した内容を自分の言葉とコードで書きます。考え方の出典は脚注で示します。

| 区分 | 扱い |
|---|---|
| Apache-2.0、CC BY、CC0 | 条件を守れば引用や翻案もできる。それでも自分で書くことを基本にする |
| 非営利（NC）、改変禁止（ND）、すべての権利を保有、記載なし | 参考と出典の表示だけにする。翻訳や翻案を載せない |

## 優先して読む文献

「読む順」は、Javaの経験がある著者が読む場合の提案です。

| 順 | 文献 | 言語 | 対象・時期 | ライセンス | 得られること |
|---|---|---|---|---|---|
| 1 | [Elixir公式 Getting Started](https://elixir.hexdocs.pm/introduction.html) | 英 | 1.20.5 | Apache-2.0 | 言語の基本。最も正確で新しい。特に[Pattern matching](https://elixir.hexdocs.pm/pattern-matching.html)、[Recursion](https://elixir.hexdocs.pm/recursion.html)、[Processes](https://elixir.hexdocs.pm/processes.html) |
| 2 | [To spawn, or not to spawn?](https://www.theerlangelist.com/article/spawn_or_not)（Saša Jurić） | 英 | 2017年 | CC BY-NC 4.0 | 考えを分けるのは関数とモジュール、実行時の性質を分けるのはプロセス、という設計の軸。ブラックジャックの例つき |
| 3 | [Process-related anti-patterns](https://elixir.hexdocs.pm/process-anti-patterns.html) | 英 | 1.20.5 | Apache-2.0 | プロセスでコードを整理する誤りなど、公式がまとめた失敗例 |
| 4 | [The Zen of Erlang](https://ferd.ca/the-zen-of-erlang.html)（Fred Hebert） | 英 | 2016年 | 記載を確認できず | 「let it crash」の意味。リンク、モニター、監視の戦略、再起動が効く理由 |
| 5 | [Elixir公式 Mix and OTP](https://elixir.hexdocs.pm/introduction-to-mix.html) | 英 | 1.20.5 | Apache-2.0 | GenServer、監視ツリー、分散までを1つの題材で作る。QuickPollの構成の参考 |

## 日本語で読める文献

| 文献 | 対象・時期 | ライセンス | 注意 |
|---|---|---|---|
| [Elixir School 日本語版](https://elixirschool.com/ja) | 継続して更新 | Apache-2.0 | 章ごとに翻訳の版が違う。確認した範囲では「パターンマッチ」は英語版1.1.1に対し1.0.2、「OTPスーパバイザ」は1.1.2に対し1.1.1と古い |
| [第二言語としてのElixir](https://en-ambi.com/itcontents/entry/2017/06/12/110000)（大原常徳） | 2017年、Elixir 1.4 | 記載を確認できず | 本書と狙いが近く、プロセスからOTPへ進む構成が参考になる。コマンドの出力は古い |

Elixir公式ガイドの、新しい日本語訳は見つけられませんでした。無料で新しく、まとまった日本語の入門文献は少ない状況です。

## Erlang/OTPと実行環境

| 文献 | 対象・時期 | ライセンス | 得られること |
|---|---|---|---|
| [OTP Design Principles](https://www.erlang.org/doc/system/design_principles.html) | OTP 29 | Apache-2.0 | 監視ツリーとビヘイビアの公式説明 |
| [Efficiency Guide: Processes](https://www.erlang.org/doc/system/eff_guide_processes.html) | OTP 29 | Apache-2.0 | プロセスのメモリ、メッセージのコピー |
| [System Limits](https://www.erlang.org/doc/system/system_limits.html) | OTP 29 | Apache-2.0 | 同時に存在できるプロセスは既定で1,048,576個 |
| [Garbage Collection](https://www.erlang.org/doc/apps/erts/garbagecollection.html) | OTP 29 | Apache-2.0 | プロセスごとのガベージコレクション |
| [The BEAM Book 初版](https://blog.stenmans.org/theBeamBook/) | 2026年も更新 | CC BY 4.0（第2版の資料は別条件） | スケジューラーとリダクション。発展的な内容 |
| [Learn You Some Erlang](https://learnyousomeerlang.com/) | 2010年代前半が中心 | CC BY-NC-ND | プロセス、エラー、監視の丁寧な説明。Erlangの構文で書かれている |
| [Let Erlang Crash](https://cloudstreet-dev.github.io/Let-Erlang-Crash/) | 不明 | CC0 | くだけた入門書。著者の実績を確認できないため、事実の出典には使わない |
| [Stuff Goes Bad: Erlang in Anger](https://www.erlang-in-anger.com/) | 2016〜2017年 | ページに著作権表示のみ | 運用と調査の方法。21章の参考 |
| [Adopting Erlang](https://adoptingerlang.org/) | 執筆途中 | CC BY-NC-SA 4.0 | 開発から運用までの進め方 |
| [Joe Armstrongの博士論文](https://erlang.org/download/armstrong_thesis_2003.pdf) | 2003年 | 記載を確認していない | 考え方の原典。4.3節「他のプロセスに誤りを直させる」と、例外と誤りの区別 |

## Javaとの比較

| 文献 | 対象・時期 | 使い方と注意 |
|---|---|---|
| [JEP 444: Virtual Threads](https://openjdk.org/jeps/444) | Java 21 | 一次資料。仮想スレッドに時間分割（一定時間で強制的に切り替えること）がないと明記 |
| [JEP 491](https://openjdk.org/jeps/491) | Java 24 | `synchronized`で仮想スレッドがOSのスレッドを占有する問題を解消。これより前の記事の批判は、もう当てはまらない |
| [JEP 440](https://openjdk.org/jeps/440)、[JEP 441](https://openjdk.org/jeps/441) | Java 21 | レコードパターンと`switch`のパターンマッチ。Javaにもパターンマッチがある |
| [JEP 505](https://openjdk.org/jeps/505)、[JEP 525](https://openjdk.org/jeps/525) | Java 25、26 | 構造化並行性。どちらもプレビュー機能。失敗の伝播と取り消しを扱うが、再起動は扱わない |
| [Elixir, Java, and the problem with OOP](https://accedia.com/insights/blog/elixir-java-and-the-problem-with-oop)（Accedia社） | 2024年 | Java経験者の実感がわかる。会社の宣伝を兼ね、Java 19を最新とするなど情報が古い。事実の出典には使わない |
| [From Java to Erlang Thinking](https://codemesh.io/archives/ldn_2012/assets/dl/techmesh-london-2012/slides/KrestenKrabThorup_FromJavaToErlangThinking.pdf)（Kresten Krab Thorup） | 2012年 | JVMで動くErlang「Erjang」の作者のスライド。多態性、カプセル化、設計の3点から比べる切り口が参考になる |

## 型、設計、Web

| 文献 | 対象・時期 | ライセンス | 章 |
|---|---|---|---|
| [Elixir v1.20の発表](https://elixir-lang.org/blog/2026/06/03/elixir-v1-20-0-released/) | 1.20 | 参考のみ | 3、15 |
| [Gradual set-theoretic types](https://elixir.hexdocs.pm/gradual-set-theoretic-types.html) | 1.20.5 | Apache-2.0 | 15 |
| [Design-related anti-patterns](https://elixir.hexdocs.pm/design-anti-patterns.html)、[Code-related anti-patterns](https://elixir.hexdocs.pm/code-anti-patterns.html) | 1.20.5 | Apache-2.0 | 4、6、7 |
| [Writing assertive code with Elixir](https://dashbit.co/blog/writing-assertive-code-with-elixir) | Dashbit社 | すべての権利を保有 | 3、7 |
| [Mocks and explicit contracts](https://dashbit.co/blog/mocks-and-explicit-contracts) | Dashbit社 | すべての権利を保有 | 8、14 |
| [Phoenix: Request life-cycle](https://phoenix.hexdocs.pm/request_lifecycle.html)、[Contexts](https://phoenix.hexdocs.pm/contexts.html) | 1.8.19 | MIT | 17 |
| [Ecto: Getting Started](https://ecto.hexdocs.pm/getting-started.html) | 最新版 | 引用前に確認 | 18 |
| [Phoenix LiveView: Welcome](https://phoenix-live-view.hexdocs.pm/welcome.html) | 最新版 | 引用前に確認 | 19 |

## 練習に使えるもの

- [Exercism Elixirトラック](https://exercism.org/tracks/elixir): 考え方を学ぶ課題44題と練習134題。無料
- [Elixir Koans](https://github.com/elixirkoans/elixir-koans): 穴埋めで文法を覚える
- [Livebook](https://livebook.dev/): 文章とコードを並べて実行できるノート

## 確認できなかったもの

次の文献は検索では見つかりましたが、自動アクセスが拒否されて本文を読めていません。必要ならブラウザーで開いて確認してください。

- Erlang Solutions社のBEAMとJVMの比較記事、ElixirとJavaの比較記事
- Mediumの「Elixir for Java Developers, Episode I」

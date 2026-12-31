/**
 * 概念の台帳。check-concepts.js が、読者が習う順番を確かめるために使う。
 *
 * - chapter: 本文で説明する章。これより前の章のElixirのコードには、出てきてはいけない
 * - code:    コードのなかで、その記法を見つける正規表現
 * - prose:   説明する章の本文に、必ずあるはずの文字列
 * - early:   説明より先に見せてよい章と、その理由
 * - ask:     理解できたかを確かめる問い（書く人が、説明を見直すときに使う）
 */
const TASTE = '1章は体験の章で、読み方の表を付けている';

module.exports = [
  { name: '#{}', chapter: 1, code: /#\{/, prose: '`#{}`', ask: '式の結果は、どこに入るか' },
  { name: 'spawn・send・receive', chapter: 9, code: /\b(spawn|send|receive)\b(?!:)/, prose: '`receive`', early: { 1: TASTE, 7: 'let it crash を見せるため。プロセスの話は9章へ案内している' }, ask: '届いた手紙は、どこにたまるか' },
  { name: 'fn', chapter: 3, code: /\bfn\b/, prose: '`fn -> ... end`', early: { 1: TASTE }, ask: '`f(1)`と`f.(1)`は、何が違うか' },
  { name: '<>', chapter: 3, code: /<>/, prose: '`<>`', ask: '文字列に`+`を使うと、どうなるか' },
  { name: '~c', chapter: 3, code: /~c["(\[]/, prose: '`~c"Hi"`', ask: '`[72, 105]`が文字に見えるのは、なぜか' },
  { name: '[先頭 | 残り]', chapter: 3, code: /\[[^\]|]*[^\]|\s]\s*\|(?=[^>|])/, prose: '| options]`', ask: '先頭に足すと、元のリストはどうなるか' },
  { name: '%{}', chapter: 3, code: /%\{/, prose: '`%{}`', ask: '`%{}`というパターンは、何に合うか' },
  { name: 'if が返す値', chapter: 3, code: /\bif\b/, prose: '`if`', ask: '`if`のなかで付け替えた変数は、外でどう見えるか' },
  { name: 'case', chapter: 3, code: /\bcase\b.*\bdo\b/, prose: '`case`', ask: 'どの節が選ばれるか' },
  { name: '^', chapter: 3, code: /\^\w/, prose: 'ピン演算子', ask: '`^`を外すと、何が起こるか' },
  { name: 'when', chapter: 3, code: /\bwhen\b/, prose: '**ガード**', ask: '形だけでは表せない条件は、どれか' },
  { name: 'try・rescue', chapter: 7, code: /\b(try do|rescue)\b/, prose: '`rescue`', early: { 3: '合わなかったことを見せるため。7章で説明すると断っている', 6: '更新の失敗を見せるため。3章の断りのあと' }, ask: '戻り値で返す失敗と、何が違うか' },
  { name: 'defp', chapter: 4, code: /\bdefp\b/, prose: '`defp`', ask: 'モジュールの外から呼ぶと、どうなるか' },
  { name: '範囲と in', chapter: 4, code: /[\w)]\.\.[\w(]/, prose: '`0..100`', early: { 1: TASTE }, ask: '両端は含まれるか' },
  { name: '&1', chapter: 4, code: /&\d/, prose: '`&1`', ask: '`fn`に書き直すと、どうなるか' },
  { name: '&関数', chapter: 4, code: /&[A-Za-z:]/, prose: '`&', ask: '関数を呼んでいるか、渡しているか' },
  { name: '|>', chapter: 4, code: /\|>/, prose: '`|>`', ask: '左の値は、右の関数の何番目に入るか' },
  { name: 'for', chapter: 5, code: /\bfor\b.*<-/, prose: '内包表記', early: { 1: TASTE }, ask: '`for`の戻り値は、何か' },
  { name: '++', chapter: 5, code: /\+\+/, prose: '`++`', ask: 'なぜ、繰り返し足すと遅いか' },
  { name: '=>', chapter: 6, code: /=>/, prose: '`=>`', early: { 4: '`{:else, 値}`の正体を見せる節で、表示の対応を示している' }, ask: '`:title`と`"title"`は、同じキーか' },
  { name: '\\\\', chapter: 4, code: /\\\\/, prose: '\\\\', ask: '省略したとき、どの値になるか' },
  { name: '%名前{}', chapter: 6, code: /%[A-Z]\w*(\.\w+)*\{/, prose: '**構造体**', ask: 'ないキーを書くと、いつわかるか' },
  { name: 'シギル', chapter: 6, code: /~[A-Zabd-z]["([{|]/, prose: '**シギル**', ask: '`~D[...]`は、どんな値になるか' },
  { name: 'with', chapter: 7, code: /^\s*with\b/, prose: '`with`', ask: '合わなかった値は、どこへ行くか' },
  { name: 'raise', chapter: 7, code: /\braise\b/, prose: '`raise`', ask: '`{:error, 理由}`と、どう使い分けるか' },
  { name: '@behaviour・@callback', chapter: 8, code: /@(behaviour|callback)\b/, prose: '`@callback`', ask: '実装を忘れると、いつわかるか' },
  { name: '::', chapter: 8, code: /\w :: |\) ::/, prose: '`::`', ask: '型の説明は、実行時に確かめられるか' },
  { name: '@impl', chapter: 8, code: /@impl\b/, prose: '`@impl true`', ask: '付けておくと、何に気づけるか' },
  { name: 'defprotocol・defimpl', chapter: 8, code: /\b(defprotocol|defimpl)\b/, prose: '`defprotocol`', ask: '約束と実装は、どちらが先に決まるか' },
  { name: 'catch', chapter: 10, code: /\bcatch\b/, prose: '`catch`', ask: '`rescue`では受け止められないのは、なぜか' },
  { name: 'use GenServer', chapter: 10, code: /\buse GenServer\b|GenServer\./, prose: '`GenServer.call', ask: 'どちらのプロセスで動くか' },
  { name: 'spawn_link', chapter: 11, code: /\bspawn_link\b/, prose: '`spawn_link/1`', ask: '相手が落ちると、自分はどうなるか' },
  { name: 'alias', chapter: 12, code: /^\s*alias /, prose: '`alias QuickPoll.Poll`', ask: '`Poll`は、何を指すか' },
  { name: '||', chapter: 13, code: /\|\|/, prose: '`||`', ask: '右側は、いつ実行されるか' },
  { name: 'ExUnitのマクロ', chapter: 14, code: /^\s*(setup|describe|test)\b.*\bdo\b/, prose: '`setup`', early: { 2: 'Mixが作るひな形にあるため' }, ask: '準備した値は、どう受け取るか' },
  { name: 'マクロの定義', chapter: 16, code: /\b(defmacro|quote|unquote)\b/, prose: '`quote`', early: { 14: '同じテストを2つに増やすため。読めなくてよい' }, ask: '関数では足りないのは、なぜか' },
  { name: '@type・@spec', chapter: 15, code: /@(type|spec)\b/, prose: '`@spec`', ask: '間違いを書くと、誰が気づくか' },
  { name: 'import', chapter: 17, code: /^\s*import /, prose: '`import', ask: '取り込んだ関数の出どころを、どう探すか' },
  { name: 'defdelegate', chapter: 17, code: /\bdefdelegate\b/, prose: '`defdelegate`', ask: '呼び出すと、どのモジュールの関数が動くか' },
  { name: '~p・~H', chapter: 17, code: /~[pH]"/, prose: '`~H`', ask: 'コンパイルのときに、何が確かめられるか' },
  { name: '=~', chapter: 17, code: /=~/, prose: '`=~`', ask: '左と右の、どちらを探すか' },
  { name: 'cond', chapter: 18, code: /\bcond do\b/, prose: '`cond`', ask: '最後の`true ->`は、何のためか' },
  { name: '@名前（定数）', chapter: 18, code: /@(?!moduledoc|doc\b|impl|spec|type|callback|behaviour|enforce_keys|primary_key)[a-z]\w*/, prose: '`@名前 値`', early: { 17: 'Phoenixが作ったファイルの一部。書き方の説明は18章' }, ask: '値は、いつ決まるか' },
];

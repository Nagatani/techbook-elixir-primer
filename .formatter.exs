# 紙面に折り返さず収まる幅（73桁）で整形する。
# docs/research/projects/ と sample-code/quick_poll/ は、それぞれのプロジェクトの設定で整形する
research = "distributed,erlang,errors,hands-on,macros,phase2,quickpoll,testing,tools"

[
  line_length: 73,
  inputs: [
    "sample-code/chapter*/**/*.{ex,exs}",
    "{exercises,appendix}/**/*.{ex,exs}",
    "docs/research/{#{research}}/**/*.{ex,exs}"
  ]
]

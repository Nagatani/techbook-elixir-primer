# 1段目: コンパイルに要る道具を入れ、配布物（リリース）を作る
ARG ELIXIR_VERSION=1.20.5
ARG OTP_VERSION=29.2.1
ARG DEBIAN_VERSION=trixie-20261218-slim

FROM docker.io/hexpm/elixir:${ELIXIR_VERSION}-erlang-${OTP_VERSION}-debian-${DEBIAN_VERSION} AS builder

RUN apt-get update \
  && apt-get install -y --no-install-recommends build-essential git ca-certificates \
  && rm -rf /var/lib/apt/lists/*

WORKDIR /app
ENV MIX_ENV=prod
RUN mix local.hex --force && mix local.rebar --force

# 変わりにくいものから順に写し、2回目からの組み立てを速くする
COPY mix.exs mix.lock ./
RUN mix deps.get --only prod --check-locked
COPY config/config.exs config/prod.exs config/
RUN mix deps.compile

COPY priv priv
COPY lib lib
RUN mix compile --warnings-as-errors

# 起動時に読む設定。変えても、コンパイルはやり直さない
COPY config/runtime.exs config/
RUN mix release

# 2段目: 動かすのに要るものだけを入れる。ElixirもMixも入らない。
# 1段目と同じ版のDebianを使い、ライブラリの食い違いを防ぐ
FROM docker.io/debian:${DEBIAN_VERSION}

RUN apt-get update \
  && apt-get install -y --no-install-recommends \
    libstdc++6 openssl libncurses6 libsctp1 ca-certificates \
  && rm -rf /var/lib/apt/lists/*

# 文字コードをUTF-8にする。決めないと、日本語の出力が崩れることがある
ENV LANG=C.UTF-8

WORKDIR /app
RUN mkdir /data && chown nobody /data
COPY --from=builder --chown=root:root /app/_build/prod/rel/quick_poll ./

# 実行中に書き込むのは /data と /tmp だけにする
ENV DATABASE_PATH=/data/quick_poll.db RELEASE_TMP=/tmp PHX_SERVER=true
VOLUME /data
USER nobody

# execの形で書き、終了の合図がErlang VMまで届くようにする
CMD ["/app/bin/quick_poll", "start"]

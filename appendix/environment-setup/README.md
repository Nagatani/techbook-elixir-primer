# 付録A 開発環境の構築

本書で使用する環境のセットアップ手順をまとめるディレクトリです。

## 推奨環境

- Elixir 1.20（1.20.5で確認）
- Erlang/OTP 29（OTP 28を使う場合は28.1以降）
- Elixirの言語サーバーに対応したエディター（Visual Studio Codeなど）
- Phoenix 1.8（第5部から使用）

## miseで導入する例

```bash
mise install erlang@29 elixir@1.20.5-otp-29
mise use erlang@29 elixir@1.20.5-otp-29
elixir --version
```

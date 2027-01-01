#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
export ERL_FLAGS="+S 1:1"
erl -noshell -eval 'io:format("OTP ~s~n", [erlang:system_info(otp_release)]), halt().'
elixir --version
gleam --version
scalac -version
java -version 2>&1
python3 --version
mkdir -p ../evidence "$tmp/"{erl,elixir,scala}
erlc -Werror -o "$tmp/erl" erl_broker.erl
elixirc -o "$tmp/elixir" elixir_broker.ex
scalac -d "$tmp/scala" Broker.scala
cp -R gleam "$tmp/gleam"
(cd "$tmp/gleam" && gleam build --target erlang)
cp "$tmp/gleam/manifest.toml" gleam/manifest.toml
timeout 240 python3 measure.py "$tmp"

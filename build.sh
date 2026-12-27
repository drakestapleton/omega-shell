#!/bin/sh
# SPDX-License-Identifier: MIT
# Copyright (c) 2026 Drake Stapleton <drake@aienos.com>
# Build omsh (Omega Shell) in Pure Seeded OM-2 for a64linux, x86linux, and a64macos.
# Strictly POSIX sh (zero bashisms).
# Usage: sh build.sh [--omc PATH] [--target host|a64linux|x86linux|a64macos|all]
set -eu

DIR=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
OMC="${OMC:-}"
TARGET="host"

while [ $# -gt 0 ]; do
  case "$1" in
    --omc) OMC="$2"; shift 2 ;;
    --target) TARGET="$2"; shift 2 ;;
    *) echo "usage: sh build.sh [--omc PATH] [--target host|a64linux|x86linux|a64macos|all]" >&2; exit 2 ;;
  esac
done

if [ -z "$OMC" ]; then
  for cand in \
    "$DIR/../omega-mv/seed/out/omc" \
    "$DIR/../bigchongus-2/seed/out/omc" \
    "$(command -v omc 2>/dev/null || true)" \
    "$HOME/.local/bin/omc"; do
    if [ -n "$cand" ] && [ -x "$cand" ]; then
      OMC="$cand"
      break
    fi
  done
fi

if [ -z "$OMC" ] || [ ! -x "$OMC" ]; then
  echo "FAIL: omc compiler not found (pass --omc PATH or install omc on PATH)" >&2
  exit 1
fi

mkdir -p "$DIR/build"

assemble_linux() {
  (printf 'om2\n'; sed -e '/^om2$/d' -e 's/^export fn /fn /' \
    "$DIR/src/core/sha256-om2.om" \
    "$DIR/src/core/osh_core.om" "$DIR/src/core/osh_layout.om" "$DIR/src/core/osh_lex.om" \
    "$DIR/src/core/osh_parse.om" "$DIR/src/core/osh_expand.om" \
    "$DIR/src/host/osh_codes.om" "$DIR/src/host/osh_req.om" "$DIR/src/host/osh_vars.om" \
    "$DIR/src/host/osh_journal.om" "$DIR/src/host/osh_caps.om" "$DIR/src/host/osh_builtin.om" \
    "$DIR/src/omsh/omsh_builtins.om" \
    "$DIR/src/host/osh_exec.om" "$DIR/src/host/osh_shell.om" \
    "$DIR/src/omsh/omsh_capfile.om" \
    "$DIR/src/host/osh_main.om")
}

build_a64linux() {
  assemble_linux | "$OMC" > "$DIR/build/omsh"
  chmod +x "$DIR/build/omsh"
  echo "BUILT build/omsh ($(wc -c < "$DIR/build/omsh" | tr -d ' ') B, a64linux)"
}

build_x86linux() {
  (printf 'target x86linux\n'; assemble_linux) | "$OMC" > "$DIR/build/omsh-x86_64"
  chmod +x "$DIR/build/omsh-x86_64"
  echo "BUILT build/omsh-x86_64 ($(wc -c < "$DIR/build/omsh-x86_64" | tr -d ' ') B, x86linux)"
}

build_a64macos() {
  (printf 'target a64macos\nom2\n'; sed -e '/^om2$/d' -e '/^target /d' -e 's/^export fn /fn /' \
    "$DIR/src/core/sha256-om2.om" "$DIR/src/omsh/omsh_macos.om") | "$OMC" > "$DIR/build/omsh-macos"
  chmod +x "$DIR/build/omsh-macos"
  echo "BUILT build/omsh-macos ($(wc -c < "$DIR/build/omsh-macos" | tr -d ' ') B, a64macos)"
}

if [ "$TARGET" = "host" ]; then
  case "$(uname -s):$(uname -m)" in
    Darwin:arm64) TARGET="a64macos" ;;
    Linux:aarch64|Linux:arm64) TARGET="a64linux" ;;
    Linux:x86_64) TARGET="x86linux" ;;
    *) echo "unsupported host $(uname -s)/$(uname -m)" >&2; exit 2 ;;
  esac
fi

case "$TARGET" in
  a64linux) build_a64linux ;;
  x86linux) build_x86linux ;;
  a64macos) build_a64macos ;;
  all)
    build_a64linux
    build_x86linux
    build_a64macos
    ;;
  *) echo "unknown target: $TARGET" >&2; exit 2 ;;
esac

<!-- SPDX-License-Identifier: MIT -->
<!-- Copyright (c) 2026 Drake Stapleton <drake@aienos.com> -->
# AGENTS.md: Building, Testing, and Benchmarking `omsh` (Omega Shell)

`omsh` is a 100% Pure Seeded Omega (`OM-2`) shell, capability-sealed script runner, and portable core utility suite (`a64linux`, `x86linux`, `a64macos`).

## Build

```sh
# Host target
sh build.sh

# All three platforms (Linux AArch64, Linux x86-64, Apple Silicon macOS)
sh build.sh --target all
```

## Verify (Unit + Functional + Capability-Seal Negative Controls)

```sh
sh tests/test_omsh.sh
./build/omsh run --receipt /tmp/omsh-example-rcpt.json examples/verify_license.omsh
cat /tmp/omsh-example-rcpt.json
```

## Architecture

- `src/core/`: Pure-OM-2 `sha256-om2.om` + POSIX shell lexer, parser, expander (`osh_core.om`, `osh_layout.om`, `osh_lex.om`, `osh_parse.om`, `osh_expand.om`).
- `src/host/`: Pure-OM-2 request decoder, variables, effect journal, capability policy (`osh_caps.om`), POSIX builtins, pipeline executor, shell loop, and CLI entry.
- `src/omsh/omsh_builtins.om`: Portable zero-fork core built-ins (`hash`/`sha256`, `stat`, `cmp`, `cat`, `head`, `wc`, `grep`, `assert`, `assert-sha256`, `echo`, `true`, `false`, `cap`, `env`, `version`, `history`).
- `src/omsh/omsh_capfile.om`: Declarative `cap` header parser, strict `omsh run` mode, and JSON provenance receipt writer (`--receipt`).
- `src/omsh/omsh_macos.om`: Standalone Apple Silicon `a64macos` Mach-O build linking only `/usr/lib/libSystem.B.dylib` (`0` `nm -u` symbols).

## Rules

- Pure Seeded `.om` only (zero C/Python runtime dependencies).
- Always run `sh tests/test_omsh.sh` and verify both positive and negative capability-seal controls before committing.
- Never leak local paths or em/en dashes in public markdown.

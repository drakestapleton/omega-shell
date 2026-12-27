# Omega Shell (`omsh`): Rethinking the Shell the Omega Way

One tiny, zero-dependency Pure Seeded Omega (`OM-2`) shell binary that replaces brittle 1970s `bash` / `zsh` / `sh` glue with **portable built-ins, declarative capability sealing, structured `--tsv`/`--json` outputs, and automatic provenance receipts**.

## Why We Built This (The 2026-12-27 Origin Moment)

On December 27, 2026, we had just compiled unmodified `blood.cpp` from a 408-byte seed into a 330 KB self-signed Apple Silicon Metal binary beating `blood.cpp` across 16 concurrent Llama-3.2-3B agents. Then, right at the finish line on a MacBook, we hit this:

```text
drakestapleton@Mac bigchongus-2 % bash blood-vs-omega/omega-blood-m2/repro.sh
bash: blood-vs-omega/omega-blood-m2/repro.sh: No such file or directory
drakestapleton@Mac bigchongus-2 % ./blood-vs-omega/omega-blood-m2/repro.sh
zsh: no such file or directory: ./blood-vs-omega/omega-blood-m2/repro.sh
```

We replaced the C compiler, the Rust compiler, the Blood compiler, the Objective-C Metal bridge, and the OS kernel, yet every repo on Earth still glues its builds and benchmarks together with 50-year-old POSIX shell scripts that fracture across `bash`, `zsh`, `sh`, `shasum` vs `sha256sum`, `stat -f` vs `stat -c`, and GNU vs BSD `time`, while giving every `curl | sh` unrestricted access to `~/.ssh` and the network.

**`omsh` fixes the shell the Omega way:**
1. **Zero OS drift, zero external tools:** Built-in FIPS 180-4 `hash`/`sha256`, `stat`, `cmp`, `cat`, `head`, `wc`, `grep`, `assert`, `assert-sha256`, `echo`, `true`, `false`, `cap`, and `env` live inside one tiny static pure-Omega binary (`233 KB` Linux ARM64 ELF, `65 KB` Apple Silicon Mach-O linking only `/usr/lib/libSystem.B.dylib` with `0` `nm -u` symbols).
2. **Permissive interactive, capability-sealed scripts:** Casual `-c` and interactive commands stay fast (`< 0.5 ms` on Spark, `< 1.8 ms` on Apple M2) with zero nagging. Running `omsh run recipe.omsh` parses declarative `cap read .` headers and **fails closed** on any unauthorized file read, write, or spawn (`denied (DENIED); nothing was done`).
3. **Structured output + automatic provenance receipts:** Pass `--tsv` or `--json` for machine-readable output (zero `awk`/`sed` scraping) and `--receipt out.json` to automatically emit input SHA-256, wall ms, capability seal state, and exit code.
4. **POSIX `sh` compatibility bridge:** Built directly on the pure-OM-2 `osh` lexer/parser/expander/executor (`1,207/1,207` tests PASS on Linux) so legacy POSIX pipelines keep working without chasing bashisms.

---

## Verified Physical Benchmarks (`Verified on 2026-12-27` UTC)

### 1. Physical Apple M2 MacBook Air (`Darwin arm64`, 200x `-c "true"`)

| Shell | Binary Size | Linked Dylibs / `nm -u` | Cold Startup (`-c true`, 200 runs) | Ratio vs `zsh` |
| --- | ---: | --- | ---: | ---: |
| **`omsh-macos` (Pure Seeded OM-2)** | **65 KB** | `libSystem.B.dylib` only (`0` `nm -u`) | **1.758 ms** | **1.73x faster** |
| `/bin/bash --norc --noprofile` | system | dynamic | 2.155 ms | 1.41x |
| `/bin/sh` | system | dynamic | 2.997 ms | 1.02x |
| `/bin/zsh -f` | system | dynamic | 3.042 ms | 1.00x |

### 2. Physical DGX Spark Grace ARMv9 (`Linux aarch64`, 300x `-c "true"`)

| Shell | Binary Size | Linkage | Cold Startup (`-c true`, 300 runs) | Ratio vs `bash` |
| --- | ---: | --- | ---: | ---: |
| **`omsh` (Pure Seeded OM-2)** | **233 KB** | Static ELF (zero libc) | **0.445 ms** | **2.60x faster** |
| `/bin/dash` | 132 KB | dynamic (`libc`) | 0.618 ms | 1.88x |
| `/bin/bash --norc --noprofile` | 1.4 MB | dynamic (`libc`, `tinfo`) | 1.159 ms | 1.00x |

---

## Quick Start

```sh
# Build omsh for your host (or --target all for a64linux + x86linux + a64macos)
sh build.sh --target all

# Run built-in portable tools (identical on Linux & macOS, zero GNU/BSD drift)
./build/omsh -c 'hash LICENSE'
./build/omsh --json -c 'hash LICENSE'
./build/omsh --tsv -c 'stat LICENSE'
./build/omsh -c 'cat LICENSE | grep MIT | wc -l'

# Run a capability-sealed .omsh recipe with an automatic JSON provenance receipt
./build/omsh run --receipt /tmp/receipt.json examples/verify_license.omsh
cat /tmp/receipt.json

# Run the full functional & capability-seal test suite
sh tests/test_omsh.sh
```

### Example Capability-Sealed Recipe ([examples/verify_license.omsh](examples/verify_license.omsh))

```sh
cap read .

echo "Verifying LICENSE under read-only current directory capability seal..."
cap
stat LICENSE
assert-sha256 LICENSE 610fb442aefb71c9272d5b4b2cf484107e033c31d0c9fb7607cb2ec59e97f6cb
```

Attempting `cat /etc/hostname` or `cat ~/.ssh/id_ed25519` inside that sealed recipe immediately fails closed with `denied (DENIED); nothing was done` (exit `1`).

## Roadmap

- **v1.0 (Shipped):** Pure-OM-2 static binaries (`a64linux`, `x86linux`, `a64macos`), 16 portable built-ins (`hash`/`sha256`, `stat`, `cmp`, `cat`, `head`, `wc`, `grep`, `assert`, `assert-sha256`, `echo`, `true`, `false`, `cap`, `env`, `version`, `history`), declarative `cap` header sealing, `--tsv`/`--json` outputs, `--receipt` provenance JSON, POSIX `sh` pipeline compatibility.
- **v1.1 (Next):** Interactive raw-TTY line editor with `Ctrl+R` fuzzy history and tab completion, `omsh --freeze <script.omsh>` native standalone compiler, built-in TLS 1.3 `fetch`, and macOS Seatbelt / Linux Landlock child-process jailing.

## License

MIT License. See [LICENSE](LICENSE) and [AGENTS.md](AGENTS.md).

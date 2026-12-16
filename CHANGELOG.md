# Changelog

All notable changes to the `gat` programming language and toolchain are documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.0.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

---

## [v1.4.0] - 2026-12-16

### Added
- **Language v1.4.0**:
  - **Module Visibility & Namespaced Imports**: `pub` visibility modifier on declarations and `import "path" as alias` namespaced module access.
  - **Trait Bounds & Associated Types**: Generic trait bounds (`fn f<T: Display>`) and associated types (`type Item;`) in `trait` / `impl` blocks.
  - **Exhaustive Match & Destructuring**: Compile-time exhaustiveness checks on `match` expressions plus nested and tuple destructuring patterns.
  - **Unified `Option<T>` / `Result<T, E>`**: Standardized across `std/*` with full `?` error propagation.
- **Stdlib & Runtime**:
  - **Pure-Gat DNS & OS CA Store**: RFC 1035 DNS resolver (`std/dns.gat`) and automatic OS root CA discovery (`std/ca.gat`) for real-world HTTPS/TLS 1.3 (`std/tls.gat`) without manual CA configuration.
  - **Unified Async I/O**: Cross-platform non-blocking async TCP reactor (`std/async.gat`) backed by `kqueue` (macOS), `epoll` (Linux), and `IOCP` + `WSAPoll` (Windows).
  - **Generic Collections & JSON**: Generic `Vec<T>` (`std/vec.gat`), `HashMap<K, V>` (`std/map.gat`), UTF-8 `String` helpers (`std/str.gat`), and `f64`-capable `std/json.gat`.
- **Compiler & Tooling**:
  - **DWARF `.debug_info`**: Full variable and type debug metadata (`__debug_info`, `__debug_abbrev`, `__debug_str`) emitted into Mach-O (macOS) and ELF64 (Linux) binaries for `lldb`/`gdb` inspection.
  - **CLI Tooling**: `gat test` (`*_test.gat` discovery + `--filter`), `gat fmt` (`--check` + multi-file string/comment-aware formatting), and `gat.lock` transitive dependency resolution + `gat verify` / `--locked`.
  - **Pure-Gat LSP Enhancements**: Incremental document sync (`textDocumentSync: 2`), `prepareRename` / `rename` (`WorkspaceEdit`), and `semanticTokens/full`.

### Fixed
- **Win64 Async & Winsock2**: Retained ARC `Result`/`Option` payloads in `__AsyncFrame_<fn>.__result` and sign-extended 32-bit `int` returns (`movsxd rax, eax`) in Win64 Winsock2 wrappers.

---

## [v1.3.0] - 2026-12-08

### Added
- **Floating-Point Types (`f64` & `f32`)**: Native IEEE 754 scalar math, comparisons, casts (`as`), and ABI calling convention across ARM64 (NEON `D0..D7`/`S0..S7`), x86-64 (SSE2 `XMM`), and WASM.
- **Full Generics & Methods**: Generic functions with type inference, nested generics (`Box<Option<i64>>`), generic methods on structs/classes, and generic trait bounds (`<T: Trait1 + Trait2>`).
- **Language Ergonomics**:
  - **Traits & Dynamic Trait Objects**: `trait` declarations with optional default methods, `impl Trait for Type` & inherent `impl Type`, compile-time bound checking, and `dyn Trait` vtable dispatch.
  - **Capturing Closures**: `|x: i64| expr`, `|| { ... }`, and `fn(...) -> ... { ... }` unified with `fn(...) -> ...` function pointers, including mutable shared captures across ARM64, x86-64, and WASM.
  - **Error Propagation (`?`)**: Postfix `?` operator on `Result<T, E>` and `Option<T>`.
  - **First-Class Slices (`[]T`)**: Heap-backed `[e1, e2, ...]` slice literals, `.len`/`.ptr`, `s[i]`/`s[i] = v`, zero-copy sub-slicing `s[lo..hi]` / `s[..hi]` / `s[lo..]` / `s[..]` (on `[]T`, `raw T`, and `string`), and `for x in s`.
  - **Match Guards & Destructuring**: `if <guard>` arms, struct destructuring in `let` and `match`, literal/variable arms, enum literal sub-patterns, multi-field `_` wildcards, and single-statement arm bodies.
- **Resumable `async`/`await` & OS Event Loop**: State-machine coroutine lowering with real `kqueue` (macOS), `epoll` (Linux), and `WSAPoll` (Windows) multiplexing in `std/event.gat`.
- **Pure-Gat TLS 1.3 (RFC 8446) & X.509 Verification**: X25519 key exchange, HKDF-SHA256, ChaCha20-Poly1305 AEAD, Ed25519 X.509 certificate verification, and OS CSPRNG (`crypto_random_bytes`), verified end-to-end against OpenSSL 3.x `s_server` and `std/http.gat` `https_get()`.
- **Complete WASM 1.0 + WASI Backend**: Branches, loops, heap bump allocator, indirect calls/closures, and WASI `fd_write` stdout verified via native-vs-WASM differential tests.
- **Native Mach-O `LC_CODE_SIGNATURE` & `-g` DWARF Debug Info**: Pure-Gat SHA-256 ad-hoc code signing (zero external `codesign` tool dependency) and line-table debug metadata.
- **Zero-Node Pure-Gat Tooling**: Native `cli/lsp.gat` (LSP 3.17) and `cli/repl.gat` compiled directly into `bin/gat`.
- **Optimizer, Atomic ARC & Register Allocation**: Thread-safe atomic ARC (`LOCK XADD` / `LDADDAL`), copy propagation, dead store elimination (DSE), leaf inlining, and expanded ARM64 `x19..x28` register allocation.
- **Compiler Hardening**: Parser/typechecker fuzzing harness (`examples/test_fuzz_parser_tc.sh`), WASM-vs-native differential test suite (`examples/test_diff_wasm_native.sh`), and live OpenSSL 3.x TLS 1.3 + HTTPS interop suite (`examples/test_tls_openssl_https.sh`).

---

## [v1.2.0] - 2026-10-14

### Added
- **Monomorphization**: Full generic struct monomorphization (`struct Box<T>`, `struct Pair<T, U>`) producing unboxed value types with zero pointer indirection.
- **Async/Await Syntax**: First-class `async fn` and `await` keywords with eager synchronous lowering (resumable state-machine coroutines and non-blocking `std/event.gat` dispatch planned).
- **SIMD 128-bit Vector Intrinsics**:
  - Integer vector ops: `simd_add_i32`, `simd_mul_i32`, `simd_add_i64`.
  - Bitwise vector ops: `simd_and_i32`, `simd_or_i32`, `simd_xor_i32`.
  - Floating-point vector ops: `simd_add_f32`, `simd_add_f64`.
  - Native code emission for ARM64 NEON (`add.4s`, `mul.4s`, `and.16b`, `orr.16b`, `eor.16b`, `fadd.4s`, `fadd.2d`) and x86_64 SSE (`movaps`, `addps`, `andps`, `orps`, `xorps`, `addpd`).
- **Interactive REPL (`gat repl`)**: Stateful interactive terminal with statement accumulation, expression evaluation, multi-line blocks, and commands (`:help`, `:clear`, `:exit`).
- **CLI Commands**:
  - `gat fmt <file.gat>`: Source code formatter with 4-space indentation and brace alignment.
  - `gat doc <file.gat>`: Automatic API documentation generator from doc comments.
  - `gat test [path]`: Native test discovery and execution harness.
- **Tail-Call Optimization (TCO)**: Self-recursive tail calls transformed into entry jumps with register updates, achieving O(1) stack space.
- **Zero-Copy JSON Streaming**: Fast field extraction (`json_extract_string`, `json_extract_int`) without full AST allocation.
- **WASM 1.0 Emitter Subset**: Emits valid WASM 1.0 modules supporting `i64` arithmetic/comparison/unary ops, locals, multi-arg direct calls, and string data segments (branches/loops/heap planned).
- **Linux ARM64 Concurrency**: Direct `sys_clone` (syscall 220) thread allocation parity with x86_64.
- **Release Packaging**: Multi-target distribution pipeline (`tools/package_release.sh`).

### Changed
- Enhanced constant propagation pass in `src/opt.gat` with algebraic identity simplifications (`x + 0`, `x * 1`, `x * 0`).
- Updated VS Code extension grammar and Language Server (LSP 3.17) completions for `async`, `await`, and SIMD builtins.

### Verified
- **100% Bitwise Self-Hosting**: Multi-stage self-compilation (`stage2 == stage3`) on macOS Apple Silicon ARM64, Linux ELF64, and Windows PE32+.

# Changelog

All notable changes to the `gat` programming language and toolchain are documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.0.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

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

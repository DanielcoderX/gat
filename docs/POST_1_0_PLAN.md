# Post-1.0 Roadmap Implementation Plan

## Shipped Tracks (v1.1 / v1.2 — Done)
1. **Stdlib Crypto & Hashing** (`std/crypto.gat`): Base64 encode/decode, SHA-256, HMAC-SHA256. (**Done**)
2. **Stdlib Async & Event-Loop Polling** (`std/event.gat`): Socket polling abstractions, event loop, timer callbacks. (**Done**)
3. **Optimizer Inlining & Dead Branch Pruning** (`src/opt.gat`): Constant conditional branch elimination, small leaf function inlining. (**Done**)
4. **Tooling: Linter & Static Analyzer** (`src/lint.gat`, `cli/gat.gat`): `gat lint <file>` static analysis tool detecting unused bindings, unreachable code, unhandled Result/Option. (**Done**)

### Execution History (v1.1 / v1.2)
- [x] 1. Crypto (`std/crypto.gat` + `examples/test_crypto.gat`)
- [x] 2. Event Polling (`std/event.gat` + `examples/test_event.gat`)
- [x] 3. Optimizer passes (`src/opt.gat` + `examples/test_opt_inline.gat`)
- [x] 4. Linter CLI (`src/lint.gat` + `gat lint`)
- [x] 5. Full regression suite & bootstrap

---

## Active Roadmap: Gat v1.3

### P0: CI, Docs & Release Readiness
- [ ] **CI & Host Auto-Target** (`.github/workflows/test.yml`): Add `actions/setup-node@v4` in `test-macos` for WASM/LSP checks; verify Linux host auto-target (`gatc` / `gat build` without `--target=linux`).
- [ ] **Stability & Roadmap Docs** (`docs/POST_1_0_PLAN.md`, `docs/STABILITY.md`): Document v1.3 roadmap, Linux ARM64 thread stabilization, and atomic ARC guarantees.

### P1: Core Language, Runtime & WASM (v1.3)
- [ ] **Scalar `f64` / `f32`** (`src/lexer.gat`, `src/tokens.gat`, `src/ast.gat`, `src/typecheck.gat`, `src/ir.gat`, `src/codegen.gat`, `src/codegen_arm64.gat`): Bootstrap-safe integer-limb decimal-to-IEEE-754 lexing, `f64`/`f32` types and `as` casts, `XMM`/`D0..D7`/`S0..S7` ABI & codegen, `print`/interpolation helpers.
- [ ] **Generics & Methods** (`src/parser.gat`, `src/desugar.gat`): Generic functions (`fn map<T, U>(...)`), nested generics (`Box<Box<i64>>`) with balanced `_L_`/`_C_`/`_R_` mangling, and methods on generic and non-generic types.
- [ ] **Real `async`/`await` + OS Poll** (`src/desugar.gat`, `std/event.gat`, `src/codegen*.gat`): Resumable state-machine frame lowering for `async fn` and `await` (including branches, loops, and `block_on`), backed by `kqueue` (macOS), `epoll` (Linux), and `WSAPoll` (Windows) instead of `proc_sleep` or stub `EVENT_READ`.
- [ ] **WASM CFG, Linear Memory & WASI** (`src/wasm.gat`): `IR_OP_BRANCH`/`JUMP`/`LABEL` lowering to WASM `block`/`loop`/`br_if` + `br_table` fallback, signed LEB128 fix, `IR_OP_CONST_STR` data section, mutable `__heap_ptr` global bump allocator, `LOAD`/`STORE`/`LOAD_INDEX`/`STORE_INDEX`, and WASI `fd_write` (`print`).

### P1/P2: Security & Concurrency
- [ ] **Pure-Gat TLS 1.3** (`std/crypto.gat`, `std/tls.gat`, `src/codegen*.gat`): OS CSPRNG (`getentropy` / `getrandom` / `RtlGenRandom`), binary-safe `TlsBuffer`, raw SHA-256 / HKDF-SHA256, X25519, ChaCha20-Poly1305 AEAD, Ed25519 + X.509 DER verification, and TLS 1.3 handshake/record layer.
- [ ] **Thread-Safe Atomic ARC & Linux ARM64 Thread Stability** (`src/codegen.gat`, `src/codegen_arm64.gat`, `std/weak.gat`): Hardware atomic ARC (`ldaxr`/`stlxr` on ARM64, `lock xadd`/`lock cmpxchg` on x86-64), two-tier strong+weak deallocation, `weak_upgrade` CAS via `strong_retain_if_nonzero`, retained `[E0006]` thread-spawn safety check, and Linux ARM64 `sys_clone`/`sys_exit`/`sys_wait4` (`__WALL`).

### P2: Optimization, Debug Info, Native Signing & Zero-Node Tooling
- [ ] **Optimizer & Register Allocation** (`src/opt.gat`, `src/regalloc.gat`): Copy propagation, dead-store elimination, general small-function inlining with recursion cycle detection, and expanded register allocation (>4 x86-64 regs including `R15`/`R11`, ARM64 `X19..X28`).
- [ ] **Debug Info (`-g`) & Native Mach-O Signing** (`src/macho.gat`, `src/main.gat`, `src/codegen*.gat`): `-g`/`--debug` DWARF v4 `.debug_line` + `LC_SYMTAB` emission and native SHA-256 `LC_CODE_SIGNATURE` emission without invoking `/usr/bin/codesign`.
- [ ] **Zero-Node Pure-Gat Tooling** (`cli/lsp.gat`, `cli/repl.gat`, `cli/gat.gat`, `editors/vscode/`): AST-backed LSP 3.17 server (`gat lsp`) and interactive REPL (`gat repl`) over raw `fd_read`/`fd_write` with zero Node.js dependency.

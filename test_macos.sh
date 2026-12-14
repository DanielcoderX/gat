#!/usr/bin/env bash
set -e

echo "=== 1. Self-Host Verification (Stage2 -> Stage3 Bitwise Identity) ==="
./bin/gatc src/compiler.gat -o bin/gatc_stage2
./bin/gatc_stage2 src/compiler.gat -o bin/gatc_stage3
./bin/gatc_stage2 src/compiler.gat -o bin/gatc_stage2.o
./bin/gatc_stage3 src/compiler.gat -o bin/gatc_stage3.o
cmp bin/gatc_stage2.o bin/gatc_stage3.o
rm -f bin/gatc_stage2 bin/gatc_stage3 bin/gatc_stage2.o bin/gatc_stage3.o
echo "  -> Self-hosting Stage2 -> Stage3 Mach-O object bitwise identity verified: 100% exact match!"

echo "=== 2. Rebuild Native macOS Binaries ==="
./bin/gatc src/compiler.gat -o bin/gatc
./bin/gatc cli/gat.gat -o bin/gat

echo "=== 3. Language Feature Tests on macOS ARM64 ==="

run_test() {
    file="$1"
    expected_code="$2"
    expect="$3"
    echo "Running $file ..."
    ./bin/gat build "$file" -o /tmp/test_bin
    set +e
    output=$(python3 -c 'import subprocess,sys; p=subprocess.run(["/tmp/test_bin","hello","world"], stdout=subprocess.PIPE, stderr=subprocess.STDOUT, timeout=30); sys.stdout.buffer.write(p.stdout); sys.exit(p.returncode)' 2>&1)
    code=$?
    set -e
    if [ "$code" -ne "$expected_code" ]; then
        echo "FAIL $file: expected exit code $expected_code, got $code"
        echo "$output"
        exit 1
    fi
    if [ -n "$expect" ] && [[ "$output" != *"$expect"* ]]; then
        echo "FAIL $file: expected '$expect' not found in '$output'"
        exit 1
    fi
    echo "  [PASS] $file"
}

run_test "examples/hello.gat" 0 "hello bootstrap!"
run_test "examples/ret42.gat" 42 ""
run_test "examples/test_features.gat" 0 "Formatted: 12345"
run_test "examples/test_enum_match.gat" 0 "Array[0]: 10, Array[2]: 30"
run_test "examples/test_cmd_arg.gat" 0 "Arg 1: hello"
run_test "examples/test_wf.gat" 0 "written: 12"
run_test "examples/test_net.gat" 0 "All Socket & Networking tests completed successfully!"
run_test "examples/test_http.gat" 0 "All HTTP 1.1 tests completed successfully!"
run_test "examples/test_http_concurrent.gat" 0 "test_http_concurrent: PASS"
run_test "examples/test_monomorph.gat" 0 "[PASS] Monomorphization tests passed successfully!"
run_test "examples/test_async_await.gat" 0 "[PASS] Async/Await and Coroutine tests passed successfully!"
run_test "examples/test_tls.gat" 0 "[PASS] TLS Record Framing, SNI & HTTPS URL Parsing Verified!"
run_test "examples/test_event.gat" 0 "All event loop tests passed successfully!"
run_test "examples/test_opt_inline.gat" 0 "All inlining and branch folding optimizations verified successfully!"
run_test "examples/test_simd.gat" 0 "[PASS] SIMD NEON/SSE intrinsics (add, and, or, xor) passed!"

echo "=== 4. v1.3 Core & Ergonomics Tests ==="
run_test "examples/test_v13_float.gat" 0 ""
run_test "examples/test_v13_generics.gat" 0 ""
run_test "examples/test_v13_async_kqueue.gat" 0 ""
run_test "examples/test_v13_tls_loopback.gat" 0 ""
run_test "examples/test_v13_arc_threads.gat" 0 ""
run_test "examples/test_v13_opt_regalloc.gat" 0 ""
run_test "examples/test_v13_ergonomics.gat" 0 "ERGONOMICS PASS"
run_test "examples/test_v14_lang.gat" 0 "V14 LANG PASS"
run_test "examples/test_v14_collections_json.gat" 0 "V14 COLLECTIONS JSON PASS"
run_test "examples/test_v14_async_io.gat" 0 "V14 ASYNC IO PASS"
run_test "examples/test_v14_dns_https.gat" 0 "V14 DNS HTTPS PASS"
bash examples/test_v13_debug_codesign.sh
bash examples/test_v13_lsp_repl.sh
bash examples/test_v14_dwarf_info.sh
bash examples/test_v14_cli_tooling.sh
bash examples/test_v14_lsp_v14.sh

echo "=== 5. Compiler Hardening (Fuzz, WASM Diff, OpenSSL TLS 1.3 / HTTPS) ==="
./examples/test_fuzz_parser_tc.sh
./examples/test_diff_wasm_native.sh
./examples/test_tls_openssl_https.sh

echo "=== 6. WASM 1.0 & LSP Verification ==="
./bin/gatc examples/test_wasm_src.gat --target=wasm -o /tmp/test_wasm_src.wasm
node -e "const fs=require('fs'); WebAssembly.instantiate(fs.readFileSync('/tmp/test_wasm_src.wasm')).then(r=>{const v=r.instance.exports.main(); if(v!==42n){console.error('FAIL WASM:',v);process.exit(1);} console.log('  [PASS] WASM test_wasm_src.gat main() =', v.toString());});"
node editors/vscode/test_lsp.js

rm -f /tmp/test_bin /tmp/test_wasm_src.wasm test_out.txt

echo ""
echo "=== All macOS ARM64 tests passed successfully! ==="

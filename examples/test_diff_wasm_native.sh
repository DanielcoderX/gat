#!/bin/bash
# ============================================================================
# examples/test_diff_wasm_native.sh - WASM vs Native Differential Execution
# ============================================================================
set -e

GATC="./bin/gatc"
TMPDIR=$(mktemp -d /tmp/gat_diff_XXXXXX)
trap 'rm -rf "$TMPDIR"' EXIT

cat > "$TMPDIR/run_wasm.mjs" <<'JSEOF'
import fs from 'fs';
const wasmPath = process.argv[2];
const bytes = fs.readFileSync(wasmPath);
let memory = null;
const dec = new TextDecoder();
let out = '';
const imports = {
  wasi_snapshot_preview1: {
    fd_write(fd, iovs, iovs_len, nwritten) {
      const dv = new DataView(memory.buffer);
      let written = 0;
      for (let i = 0; i < iovs_len; i++) {
        const ptr = dv.getUint32(iovs + i * 8, true);
        const len = dv.getUint32(iovs + i * 8 + 4, true);
        const slice = new Uint8Array(memory.buffer, ptr, len);
        if (fd === 1 || fd === 2) out += dec.decode(slice);
        written += len;
      }
      dv.setUint32(nwritten, written, true);
      return 0;
    }
  }
};
const { instance } = await WebAssembly.instantiate(bytes, imports);
memory = instance.exports.memory;
if (typeof instance.exports._start === 'function') {
  instance.exports._start();
} else if (typeof instance.exports.main === 'function') {
  instance.exports.main();
}
process.stdout.write(out);
JSEOF

run_diff_case() {
    local name="$1"
    local src="$2"
    local f="$TMPDIR/${name}.gat"
    printf "%s\n" "$src" > "$f"
    "$GATC" "$f" -o "$TMPDIR/${name}.native" > /dev/null
    "$GATC" --target=wasm "$f" -o "$TMPDIR/${name}.wasm" > /dev/null
    local nat_out wasm_out
    nat_out=$("$TMPDIR/${name}.native")
    wasm_out=$(node "$TMPDIR/run_wasm.mjs" "$TMPDIR/${name}.wasm")
    if [ "$nat_out" != "$wasm_out" ]; then
        echo "DIFF FAIL ($name):"
        echo "  native: [$nat_out]"
        echo "  wasm:   [$wasm_out]"
        exit 1
    fi
    echo "  diff [$name] OK: $(echo "$nat_out" | tr '\n' ' ')"
}

echo "Running WASM vs Native differential tests..."

run_diff_case "arith_rec" '
fn fib(n: i64) -> i64 {
    if n <= 1 { return n; }
    return fib(n - 1) + fib(n - 2);
}
fn main() -> i64 {
    let s: i64 = 0;
    let i: i64 = 1;
    while i <= 10 {
        s = s + fib(i);
        i = i + 1;
    }
    print(s, "\n");
    return 0;
}
'

run_diff_case "slices_loop" '
fn sum_s(xs: []i64) -> i64 {
    let t: i64 = 0;
    for v in xs { t = t + v; }
    return t;
}
fn main() -> i64 {
    let a: []i64 = [3, 6, 9, 12, 15];
    let b = a[1..4];
    b[1] = 20;
    print(sum_s(a), " ", sum_s(b), " ", b.len, "\n");
    return 0;
}
'

run_diff_case "closures_mut" '
fn make_mul(k: i64) -> fn(i64) -> i64 {
    return |x: i64| -> i64 { return x * k; };
}
fn main() -> i64 {
    let f = make_mul(7);
    let acc: i64 = 10;
    let bump = |d: i64| -> i64 {
        acc = acc + d;
        return acc;
    };
    print(f(6), " ", bump(5), " ", bump(8), " ", acc, "\n");
    return 0;
}
'

run_diff_case "match_struct_guards" '
struct Pair { a: i64; b: i64; }
fn classify(p: Pair) -> i64 {
    match p {
        Pair { a: 0, b } => return b + 100,
        Pair { a, b } if a > b => return a - b,
        Pair { a, b } => return a + b
    }
    return 0;
}
fn main() -> i64 {
    let p1 = new Pair { a: 0, b: 7 };
    let p2 = new Pair { a: 10, b: 3 };
    let p3 = new Pair { a: 4, b: 9 };
    print(classify(p1), " ", classify(p2), " ", classify(p3), "\n");
    return 0;
}
'

run_diff_case "traits_dyn" '
trait Val {
    fn get(self) -> i64;
    fn twice(self) -> i64 { return self.get() * 2; }
}
class BoxA { v: i64; }
struct BoxB { v: i64; }
impl Val for BoxA { fn get(self) -> i64 { return self.v + 1; } }
impl Val for BoxB { fn get(self) -> i64 { return self.v * 3; } }
fn eval(x: Val) -> i64 { return x.twice(); }
fn main() -> i64 {
    let a = new BoxA { v: 10 };
    let b = new BoxB { v: 5 };
    print(eval(a), " ", eval(b), "\n");
    return 0;
}
'

echo "DIFF WASM VS NATIVE PASS"

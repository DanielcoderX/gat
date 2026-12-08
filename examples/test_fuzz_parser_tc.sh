#!/bin/bash
# ============================================================================
# examples/test_fuzz_parser_tc.sh - Parser/Typechecker Fuzz & Negative Tests
# ============================================================================
set -e

GATC="./bin/gatc"
GAT="./bin/gat"
TMPDIR=$(mktemp -d /tmp/gat_fuzz_XXXXXX)
trap 'rm -rf "$TMPDIR"' EXIT

echo "[1/2] Negative ergonomic & semantic compile-error checks..."

check_fails_with() {
    local name="$1"
    local code="$2"
    local expect="$3"
    local f="$TMPDIR/${name}.gat"
    printf "%s\n" "$code" > "$f"
    set +e
    out=$("$GAT" check "$f" 2>&1)
    rc=$?
    set -e
    if [ "$rc" -eq 0 ] || [ "$rc" -ge 128 ]; then
        echo "FAIL ($name): expected non-zero non-crash exit, got $rc"
        echo "$out"
        exit 1
    fi
    if ! echo "$out" | grep -q "$expect"; then
        echo "FAIL ($name): expected '$expect' in output:"
        echo "$out"
        exit 1
    fi
}

check_fails_with "missing_trait_method" '
trait Foo { fn bar(self) -> i64; }
struct S { x: i64; }
impl Foo for S {}
fn main() -> i64 { return 0; }
' "E0013"

check_fails_with "unsatisfied_trait_bound" '
trait Foo { fn bar(self) -> i64; }
struct S { x: i64; }
fn use_foo<T: Foo>(v: T) -> i64 { return 0; }
fn main() -> i64 { let s = new S { x: 1 }; return use_foo(s); }
' "E0014"

check_fails_with "bad_try_return" '
import "std/option.gat";
fn bad() -> i64 {
    let o: Option<i64> = Option.Some(1);
    let x = o?;
    return x;
}
fn main() -> i64 { return bad(); }
' "E0012"

echo "  Negative ergonomic checks PASSED!"

echo "[2/2] Fuzzing lexer/parser/typechecker with 120 malformed/edge inputs..."
python3 - "$GATC" "$TMPDIR" <<'PYEOF'
import os, random, subprocess, sys

gatc, tmpdir = sys.argv[1], sys.argv[2]
rng = random.Random(1337)

seeds = [
    "",
    "fn",
    "fn main(",
    "fn main() -> {",
    "fn main() -> i64 { let x = ; }",
    "fn main() -> i64 { @#$%^&`~ }",
    "fn main() -> i64 { let s = \"unterminated",
    "fn main() -> i64 { match x { => } }",
    "fn main() -> i64 { let f = |x, y| -> ; }",
    "fn main() -> i64 { let a = [1, 2, ; let b = a[..]; }",
    "trait T { fn m(self) -> ;",
    "impl T for { fn m(self) { } }",
    "struct A<T,> { x: []T; }",
    "fn main() -> i64 { return (((((((((1))))))); }",
    "fn main() -> i64 { let Point { x: , y } = p; }",
    "fn main() -> i64 { x???; return 0; }",
    "enum E { A(i64, ), B( }",
    "class C { x: fn(i64, -> i64; }",
    "fn f<T: A + + B>(x: T) -> T { return x; }",
    "fn main() -> i64 { for x in [1,2,3] { return x; } }",
]

tokens = [
    "fn", "let", "struct", "class", "enum", "trait", "impl", "dyn",
    "match", "if", "else", "while", "for", "in", "return", "new", "as",
    "i64", "f64", "string", "bool", "x", "y", "0", "42", "\"hi\"",
    "(", ")", "{", "}", "[", "]", "<", ">", ":", ";", ",", ".", "..",
    "=", "==", "=>", "->", "|", "||", "?", "+", "-", "*", "/", "!", "@", "$"
]

for i in range(100):
    n = rng.randint(1, 28)
    s = " ".join(rng.choice(tokens) for _ in range(n))
    seeds.append(s)

crashes = 0
for idx, src in enumerate(seeds):
    p = os.path.join(tmpdir, f"fuzz_{idx}.gat")
    out_bin = os.path.join(tmpdir, f"fuzz_{idx}.bin")
    with open(p, "w") as f:
        f.write(src)
    try:
        res = subprocess.run([gatc, p, "-o", out_bin], capture_output=True, timeout=5)
        if res.returncode < 0 or res.returncode >= 128:
            print(f"CRASH on case {idx} (rc={res.returncode}): {src!r}")
            crashes += 1
    except subprocess.TimeoutExpired:
        print(f"HANG on case {idx}: {src!r}")
        crashes += 1

if crashes > 0:
    print(f"FUZZ FAILED: {crashes} crashes/hangs")
    sys.exit(1)
print(f"  Fuzz passed: {len(seeds)}/{len(seeds)} cases, 0 crashes, 0 hangs!")
PYEOF

echo "FUZZ & NEGATIVE TESTS PASS"

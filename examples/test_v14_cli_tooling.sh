#!/bin/bash
set -e
echo "=== V14 CLI Tooling Test (fmt, test, gat.lock) ==="
ROOT_DIR=$(pwd)
GAT_BIN="$ROOT_DIR/bin/gat"
WORK="/tmp/v14_cli_$$"
trap 'rm -rf "$WORK"' EXIT
mkdir -p "$WORK/dep_b" "$WORK/dep_a" "$WORK/proj"

# 1. Test gat fmt --check & fmt
cat > "$WORK/fmt_sample.gat" <<'EOF'
fn main() -> i64 {
let s = "keep { braces }"; // comment {
    if true {
  print(s, "\n");


}
return 0;
}
EOF

if "$GAT_BIN" fmt --check "$WORK/fmt_sample.gat" >/dev/null 2>&1; then
    echo "FAIL: fmt --check should fail on unformatted file"
    exit 1
fi
"$GAT_BIN" fmt "$WORK/fmt_sample.gat"
"$GAT_BIN" fmt --check "$WORK/fmt_sample.gat"

# 2. Test gat test discovery + --filter
cat > "$WORK/proj/alpha_test.gat" <<'EOF'
fn main() -> i64 { print("alpha ok\n"); return 0; }
EOF
cat > "$WORK/proj/beta_test.gat" <<'EOF'
fn main() -> i64 { print("beta fail\n"); return 1; }
EOF

(cd "$WORK/proj" && "$GAT_BIN" test --filter alpha .) | grep -q "1/1 passed"

# 3. Test transitive deps + gat.lock + gat verify + tamper rejection
cat > "$WORK/dep_b/gat.mod" <<'EOF'
module dep_b
EOF
cat > "$WORK/dep_b/lib.gat" <<'EOF'
fn dep_b_val() -> i64 { return 40; }
EOF

cat > "$WORK/dep_a/gat.mod" <<EOF
module dep_a
require $WORK/dep_b v1.0.0
EOF
cat > "$WORK/dep_a/lib.gat" <<'EOF'
fn dep_a_val() -> i64 { return 2; }
EOF

cat > "$WORK/proj/gat.mod" <<EOF
module proj
require $WORK/dep_a v1.0.0
EOF
cat > "$WORK/proj/main.gat" <<'EOF'
fn main() -> i64 { print("ok\n"); return 0; }
EOF

(cd "$WORK/proj" && "$GAT_BIN" fetch)
grep -q "lock dep_a " "$WORK/proj/gat.lock"
grep -q "lock dep_b " "$WORK/proj/gat.lock"
(cd "$WORK/proj" && "$GAT_BIN" verify)
(cd "$WORK/proj" && "$GAT_BIN" fetch --locked)
(cd "$WORK/proj" && "$GAT_BIN" build main.gat -o "$WORK/proj/app.out")

# Tamper dep_a -> must fail verify and build
echo "fn tampered() -> i64 { return 99; }" >> "$WORK/proj/.gat/deps/dep_a/lib.gat"
if (cd "$WORK/proj" && "$GAT_BIN" verify) >/dev/null 2>&1; then
    echo "FAIL: gat verify should reject tampered dep"
    exit 1
fi
if (cd "$WORK/proj" && "$GAT_BIN" build main.gat -o "$WORK/proj/app2.out") >/dev/null 2>&1; then
    echo "FAIL: gat build should reject tampered gat.lock dep"
    exit 1
fi

echo "V14 CLI TOOLING PASS"

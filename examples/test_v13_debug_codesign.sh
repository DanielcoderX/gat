#!/usr/bin/env bash
set -euo pipefail

REPO_DIR="${1:-/Users/dx/Desktop/gat}"
TMP_SRC="/tmp/gat_debug_sample.gat"
OUT_BIN="/tmp/gat_debug_sample_bin"
TRAP_DIR="/tmp/gat_codesign_trap_bin"
TRAP_LOG="/tmp/gat_codesign_invoked.log"

cat > "$TMP_SRC" << 'EOF'
fn helper_sum(a: i64, b: i64) -> i64 {
    let s = a + b;
    return s * 2;
}

fn main() -> i64 {
    let x = helper_sum(10, 11);
    if x != 42 {
        return 1;
    }
    print("debug_ok:", x, "\n");
    return 0;
}
EOF

rm -rf "$TRAP_DIR" "$TRAP_LOG" "$OUT_BIN"
mkdir -p "$TRAP_DIR"
cat > "$TRAP_DIR/codesign" << EOF
#!/bin/sh
echo "TRAP: codesign invoked with: \$*" >> "$TRAP_LOG"
exit 99
EOF
chmod +x "$TRAP_DIR/codesign"

GATC_BIN="${GATC_BIN:-$REPO_DIR/bin/gatc}"
cd "$REPO_DIR"

# 1. Compile with -g while PATH has trap codesign first
PATH="$TRAP_DIR:$PATH" "$GATC_BIN" "$TMP_SRC" -g -o "$OUT_BIN"

if [ -f "$TRAP_LOG" ]; then
    echo "[FAIL] codesign was invoked during gatc execution:"
    cat "$TRAP_LOG"
    exit 1
fi

# Verify binary does not embed external codesign shell invocation
if strings "$GATC_BIN" | grep -qE "/usr/bin/codesign|codesign -s"; then
    echo "[FAIL] $GATC_BIN still contains external codesign command string"
    exit 1
fi

# 2. Execute compiled binary
chmod +x "$OUT_BIN"
RUN_OUT=$("$OUT_BIN")
if [ "$RUN_OUT" != "debug_ok:42" ]; then
    echo "[FAIL] unexpected binary output: $RUN_OUT"
    exit 1
fi

# 3. Verify native LC_CODE_SIGNATURE with Apple codesign -v
codesign -v --strict "$OUT_BIN"
codesign -dv "$OUT_BIN" 2>&1 | grep -q "adhoc" || true

# 4. Verify Mach-O load commands (LC_CODE_SIGNATURE, LC_SYMTAB, __DWARF / __debug_line)
OTOOL_OUT=$(otool -l "$OUT_BIN")
echo "$OTOOL_OUT" | grep -q "LC_CODE_SIGNATURE"
echo "$OTOOL_OUT" | grep -q "LC_SYMTAB"
echo "$OTOOL_OUT" | grep -q "__DWARF"
echo "$OTOOL_OUT" | grep -q "__debug_line"

# 5. Verify DWARF .debug_line via dwarfdump
DWARF_OUT=$(dwarfdump --debug-line "$OUT_BIN")
echo "$DWARF_OUT" | grep -qi "Line Table\|Address\|file_names\|gat_debug_sample"

# 6. Verify symbol table via nm
NM_OUT=$(nm "$OUT_BIN")
echo "$NM_OUT" | grep -q "_main"
echo "$NM_OUT" | grep -q "helper_sum"

rm -rf "$TRAP_DIR" "$TRAP_LOG" "$TMP_SRC" "$OUT_BIN"
echo "[PASS] test_debug_codesign"

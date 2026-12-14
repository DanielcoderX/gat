#!/bin/bash
set -e
echo "=== V14 DWARF .debug_info Test ==="
MAC_BIN="/tmp/v14_dwarf_mac_$$"
LIN_BIN="/tmp/v14_dwarf_lin_$$"
trap 'rm -f "$MAC_BIN" "$LIN_BIN"' EXIT

./bin/gatc examples/test_v14_dwarf_info.gat -g -o "$MAC_BIN"
"$MAC_BIN" | grep -q "sum=59"

echo "--- dwarfdump --debug-info ---"
DUMP_OUT=$(dwarfdump --debug-info "$MAC_BIN")
echo "$DUMP_OUT" | grep -q "DW_TAG_compile_unit"
echo "$DUMP_OUT" | grep -q "DW_TAG_subprogram"
echo "$DUMP_OUT" | grep -q "helper_sum"
echo "$DUMP_OUT" | grep -q "DW_TAG_formal_parameter"
echo "$DUMP_OUT" | grep -q "DW_TAG_variable"
echo "$DUMP_OUT" | grep -q "DW_TAG_structure_type"

echo "--- dwarfdump --verify ---"
dwarfdump --verify "$MAC_BIN" | grep -q "No errors."

echo "--- lldb image lookup (vars/types) ---"
LLDB_OUT=$(lldb --batch -o "image lookup -n helper_sum -v" "$MAC_BIN" 2>&1)
echo "$LLDB_OUT"
echo "$LLDB_OUT" | grep -q 'Variable:.*name = "x"'
echo "$LLDB_OUT" | grep -q 'Variable:.*name = "y"'
echo "$LLDB_OUT" | grep -q 'Variable:.*name = "total"'
echo "$LLDB_OUT" | grep -q 'Variable:.*name = "p"'

echo "--- Linux ELF64 -g ---"
./bin/gatc examples/test_v14_dwarf_info.gat --target=linux -g -o "$LIN_BIN"
dwarfdump --debug-info "$LIN_BIN" | grep -q "helper_sum"

echo "V14 DWARF INFO PASS"

#!/usr/bin/env bash
set -euo pipefail

REPO_DIR="${1:-/Users/dx/Desktop/gat}"
cd "$REPO_DIR"

GAT_BIN="${GAT_BIN:-$REPO_DIR/bin/gat}"
# Strip node completely from PATH
export PATH="/usr/bin:/bin"
if command -v node >/dev/null 2>&1; then
    echo "[FAIL] node still reachable in stripped PATH: $(command -v node)"
    exit 1
fi

# ----------------------------------------------------------------------------
# 1. Pure-Gat LSP 3.17 JSON-RPC Test (zero node)
# ----------------------------------------------------------------------------
/usr/bin/python3 - "$GAT_BIN" << 'PYEOF'
import json
import os
import subprocess
import sys

gat_bin = sys.argv[1]
clean_env = {"PATH": "/usr/bin:/bin", "HOME": os.environ.get("HOME", "/tmp"), "TMPDIR": os.environ.get("TMPDIR", "/tmp")}

proc = subprocess.Popen(
    [gat_bin, "lsp"],
    stdin=subprocess.PIPE,
    stdout=subprocess.PIPE,
    stderr=subprocess.PIPE,
    env=clean_env,
)

def send_msg(obj):
    body = json.dumps(obj).encode("utf-8")
    frame = f"Content-Length: {len(body)}\r\n\r\n".encode("ascii") + body
    proc.stdin.write(frame)
    proc.stdin.flush()

def read_msg():
    headers = {}
    while True:
        line = proc.stdout.readline()
        if not line:
            raise RuntimeError("EOF reading LSP header")
        s = line.decode("ascii", errors="replace").strip()
        if s == "":
            break
        if ":" not in s:
            raise RuntimeError(f"Non-LSP stdout leak detected: {s!r}")
        k, v = s.split(":", 1)
        headers[k.strip().lower()] = v.strip()
    clen = int(headers["content-length"])
    payload = proc.stdout.read(clen)
    return json.loads(payload.decode("utf-8"))

def read_until_id(target_id):
    notifs = []
    while True:
        msg = read_msg()
        if msg.get("id") == target_id:
            return msg, notifs
        notifs.append(msg)

# 1. initialize
send_msg({
    "jsonrpc": "2.0",
    "id": 1,
    "method": "initialize",
    "params": {"processId": os.getpid(), "rootUri": None, "capabilities": {}}
})
init_resp, _ = read_until_id(1)
caps = init_resp.get("result", {}).get("capabilities", {})
assert caps.get("definitionProvider"), f"missing definitionProvider: {init_resp}"
assert caps.get("hoverProvider"), f"missing hoverProvider: {init_resp}"
assert caps.get("documentSymbolProvider"), f"missing documentSymbolProvider: {init_resp}"
assert caps.get("completionProvider"), f"missing completionProvider: {init_resp}"

# 2. initialized
send_msg({"jsonrpc": "2.0", "method": "initialized", "params": {}})

# 3. didOpen valid doc -> publishDiagnostics (empty)
valid_uri = "file:///tmp/gat_lsp_test_ok.gat"
valid_src = (
    "struct Pt {\n"
    "    x: i64;\n"
    "}\n"
    "fn calc_double(v: i64) -> i64 {\n"
    "    return v * 2;\n"
    "}\n"
    "fn main() -> i64 {\n"
    "    let res = calc_double(21);\n"
    "    return res;\n"
    "}\n"
)
send_msg({
    "jsonrpc": "2.0",
    "method": "textDocument/didOpen",
    "params": {"textDocument": {"uri": valid_uri, "languageId": "gat", "version": 1, "text": valid_src}}
})
diag_ok = read_msg()
assert diag_ok.get("method") == "textDocument/publishDiagnostics", f"expected publishDiagnostics: {diag_ok}"
assert len(diag_ok["params"]["diagnostics"]) == 0, f"expected 0 diagnostics: {diag_ok}"

# 4. didOpen invalid doc -> publishDiagnostics (non-empty)
bad_uri = "file:///tmp/gat_lsp_test_bad.gat"
send_msg({
    "jsonrpc": "2.0",
    "method": "textDocument/didOpen",
    "params": {"textDocument": {"uri": bad_uri, "languageId": "gat", "version": 1, "text": "fn main() -> i64 {\n    return unknown_sym;\n}\n"}}
})
diag_bad = read_msg()
assert diag_bad.get("method") == "textDocument/publishDiagnostics", f"expected publishDiagnostics: {diag_bad}"
assert len(diag_bad["params"]["diagnostics"]) >= 1, f"expected >=1 diagnostic: {diag_bad}"

# 5. definition on calc_double call (line 7, col 15)
send_msg({
    "jsonrpc": "2.0",
    "id": 2,
    "method": "textDocument/definition",
    "params": {"textDocument": {"uri": valid_uri}, "position": {"line": 7, "character": 16}}
})
def_resp, _ = read_until_id(2)
def_res = def_resp.get("result")
assert def_res is not None, f"expected definition result: {def_resp}"

# 6. hover on calc_double
send_msg({
    "jsonrpc": "2.0",
    "id": 3,
    "method": "textDocument/hover",
    "params": {"textDocument": {"uri": valid_uri}, "position": {"line": 7, "character": 16}}
})
hov_resp, _ = read_until_id(3)
assert hov_resp.get("result") is not None, f"expected hover result: {hov_resp}"

# 7. documentSymbol
send_msg({
    "jsonrpc": "2.0",
    "id": 4,
    "method": "textDocument/documentSymbol",
    "params": {"textDocument": {"uri": valid_uri}}
})
sym_resp, _ = read_until_id(4)
syms = sym_resp.get("result", [])
sym_names = [s.get("name") for s in syms]
assert "calc_double" in sym_names and "main" in sym_names, f"unexpected symbols: {sym_names}"

# 8. completion
send_msg({
    "jsonrpc": "2.0",
    "id": 5,
    "method": "textDocument/completion",
    "params": {"textDocument": {"uri": valid_uri}, "position": {"line": 8, "character": 4}}
})
comp_resp, _ = read_until_id(5)
comp_items = comp_resp.get("result", [])
if isinstance(comp_items, dict):
    comp_items = comp_items.get("items", [])
assert len(comp_items) > 0, f"expected completion items: {comp_resp}"

# 9. shutdown & exit
send_msg({"jsonrpc": "2.0", "id": 6, "method": "shutdown", "params": None})
shut_resp, _ = read_until_id(6)
assert "result" in shut_resp, f"shutdown failed: {shut_resp}"
send_msg({"jsonrpc": "2.0", "method": "exit", "params": None})

rc = proc.wait(timeout=10)
stderr_out = proc.stderr.read().decode("utf-8", errors="replace")
assert rc == 0, f"LSP exited {rc}, stderr={stderr_out}"
print("[PASS] pure-Gat LSP 3.17 test (zero node)")
PYEOF

# ----------------------------------------------------------------------------
# 2. Pure-Gat REPL Interactive Session Test (zero node)
# ----------------------------------------------------------------------------
REPL_OUT=$(printf ':help\nfn add1(x: i64) -> i64 {\n    return x + 1;\n}\nprint("repl_val=", add1(41), "\\n");\n:clear\n:exit\n' | env -i PATH="/usr/bin:/bin" HOME="${HOME:-/tmp}" TMPDIR="${TMPDIR:-/tmp}" "$GAT_BIN" repl)

echo "$REPL_OUT" | grep -qi "help\|exit\|clear"
echo "$REPL_OUT" | grep -q "repl_val=42"
echo "[PASS] pure-Gat REPL test (zero node)"

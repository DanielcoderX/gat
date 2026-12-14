#!/bin/bash
set -e
echo "=== V14 Pure-Gat LSP Test (Incremental Sync, Rename, SemanticTokens) ==="

python3 - <<'PY'
import json, subprocess

proc = subprocess.Popen(
    ["./bin/gat", "lsp"],
    stdin=subprocess.PIPE,
    stdout=subprocess.PIPE,
    stderr=subprocess.PIPE,
)

def send(msg):
    body = json.dumps(msg).encode("utf-8")
    pkt = f"Content-Length: {len(body)}\r\n\r\n".encode("ascii") + body
    proc.stdin.write(pkt)
    proc.stdin.flush()

def recv():
    headers = b""
    while b"\r\n\r\n" not in headers:
        b1 = proc.stdout.read(1)
        if not b1:
            raise RuntimeError("EOF reading LSP headers")
        headers += b1
    length = 0
    for line in headers.decode("ascii").split("\r\n"):
        if line.lower().startswith("content-length:"):
            length = int(line.split(":", 1)[1].strip())
    body = proc.stdout.read(length)
    return json.loads(body.decode("utf-8"))

def recv_id(target_id):
    while True:
        msg = recv()
        if msg.get("id") == target_id:
            return msg

send({"jsonrpc": "2.0", "id": 1, "method": "initialize", "params": {"rootUri": "file:///tmp"}})
init_res = recv_id(1)
caps = init_res["result"]["capabilities"]
assert caps["textDocumentSync"] == 2, f"expected sync=2, got {caps['textDocumentSync']}"
assert caps["renameProvider"]["prepareProvider"] is True
assert caps["semanticTokensProvider"]["full"] is True
send({"jsonrpc": "2.0", "method": "initialized", "params": {}})

uri = "file:///tmp/lsp_v14_test.gat"
src0 = "fn add_one(old_val: i64) -> i64 {\n    // old_val in comment\n    return old_val + 1;\n}\n"
send({"jsonrpc": "2.0", "method": "textDocument/didOpen", "params": {
    "textDocument": {"uri": uri, "languageId": "gat", "version": 1, "text": src0}
}})

# Incremental change: replace first 'old_val' (line 0, chars 11..18) and third 'old_val' (line 2, chars 11..18)
send({"jsonrpc": "2.0", "method": "textDocument/didChange", "params": {
    "textDocument": {"uri": uri, "version": 2},
    "contentChanges": [
        {"range": {"start": {"line": 0, "character": 11}, "end": {"line": 0, "character": 18}}, "text": "alpha_val"},
        {"range": {"start": {"line": 2, "character": 11}, "end": {"line": 2, "character": 18}}, "text": "alpha_val"},
    ]
}})

send({"jsonrpc": "2.0", "id": 2, "method": "textDocument/prepareRename", "params": {
    "textDocument": {"uri": uri}, "position": {"line": 2, "character": 13}
}})
prep = recv_id(2)["result"]
assert prep["placeholder"] == "alpha_val", f"unexpected prepareRename: {prep}"

send({"jsonrpc": "2.0", "id": 3, "method": "textDocument/rename", "params": {
    "textDocument": {"uri": uri}, "position": {"line": 2, "character": 13}, "newName": "beta_val"
}})
ren = recv_id(3)["result"]
edits = ren["changes"][uri]
assert len(edits) == 2, f"expected 2 rename edits, got {edits}"
assert edits[0]["newText"] == "beta_val"

send({"jsonrpc": "2.0", "id": 4, "method": "textDocument/semanticTokens/full", "params": {
    "textDocument": {"uri": uri}
}})
tok_data = recv_id(4)["result"]["data"]
assert len(tok_data) > 0 and len(tok_data) % 5 == 0, f"bad semanticTokens data len={len(tok_data)}"

send({"jsonrpc": "2.0", "method": "textDocument/didClose", "params": {"textDocument": {"uri": uri}}})
send({"jsonrpc": "2.0", "id": 5, "method": "shutdown", "params": None})
recv_id(5)
send({"jsonrpc": "2.0", "method": "exit", "params": None})
rc = proc.wait(timeout=5)
assert rc == 0, f"expected exit 0, got {rc}"
print("V14 LSP PASS")
PY

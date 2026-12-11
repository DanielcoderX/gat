#!/bin/bash
# ============================================================================
# examples/test_tls_openssl_https.sh - Real OpenSSL 3.x TLS 1.3 & HTTPS Interop
# ============================================================================
set -e

OPENSSL_BIN=""
SYS_OPENSSL=$(command -v openssl || true)
for cand in "/opt/homebrew/opt/openssl@3/bin/openssl" "/opt/homebrew/bin/openssl" "/usr/local/opt/openssl@3/bin/openssl" "$SYS_OPENSSL"; do
    if [ -n "$cand" ] && [ -x "$cand" ]; then
        if "$cand" version 2>/dev/null | grep -qi "OpenSSL 3"; then
            OPENSSL_BIN="$cand"
            break
        fi
    fi
done
if [ -z "$OPENSSL_BIN" ]; then
    echo "SKIP: OpenSSL 3 not found"
    exit 0
fi

GATC="./bin/gatc"
TMPDIR=$(mktemp -d /tmp/gat_tls_XXXXXX)
SERVER_PID=""
cleanup() {
    if [ -n "$SERVER_PID" ]; then
        kill "$SERVER_PID" 2>/dev/null || true
        wait "$SERVER_PID" 2>/dev/null || true
    fi
    rm -rf "$TMPDIR"
}
trap cleanup EXIT

echo "Generating Ed25519 X.509 cert with SAN (127.0.0.1, localhost)..."
cat > "$TMPDIR/ext.cnf" <<'EOF'
[req]
distinguished_name = dn
x509_extensions = v3_ext
prompt = no
[dn]
CN = 127.0.0.1
[v3_ext]
subjectAltName = IP:127.0.0.1,DNS:localhost
basicConstraints = CA:TRUE
EOF

"$OPENSSL_BIN" genpkey -algorithm ED25519 -out "$TMPDIR/key.pem" 2>/dev/null
"$OPENSSL_BIN" req -new -x509 -key "$TMPDIR/key.pem" -out "$TMPDIR/cert.pem" -days 1 -config "$TMPDIR/ext.cnf" 2>/dev/null
CA_PUB_HEX=$("$OPENSSL_BIN" pkey -in "$TMPDIR/key.pem" -pubout -outform DER 2>/dev/null | tail -c 32 | xxd -p -c 64)

printf "GAT_OPENSSL_TLS13_OK\n" > "$TMPDIR/hello.txt"

# Pick an available ephemeral port
PORT=$(python3 -c 'import socket; s=socket.socket(); s.bind(("127.0.0.1",0)); print(s.getsockname()[1]); s.close()')

echo "Starting OpenSSL s_server (TLS 1.3, ChaCha20-Poly1305, X25519) on 127.0.0.1:$PORT..."
(cd "$TMPDIR" && "$OPENSSL_BIN" s_server -tls1_3 \
    -ciphersuites TLS_CHACHA20_POLY1305_SHA256 \
    -groups X25519 \
    -accept "127.0.0.1:$PORT" \
    -cert "$TMPDIR/cert.pem" \
    -key "$TMPDIR/key.pem" \
    -WWW > "$TMPDIR/server.log" 2>&1) &
SERVER_PID=$!

# Wait for server to listen
python3 - "$PORT" <<'PYEOF'
import socket, sys, time
port = int(sys.argv[1])
for _ in range(50):
    try:
        s = socket.create_connection(("127.0.0.1", port), timeout=0.1)
        s.close()
        sys.exit(0)
    except OSError:
        time.sleep(0.05)
print("FAIL: openssl s_server did not start")
sys.exit(1)
PYEOF

echo "Compiling & running Gat TLS 1.3 / HTTPS interop client..."
"$GATC" examples/test_tls_openssl_client.gat -o "$TMPDIR/tls_client" > /dev/null
"$TMPDIR/tls_client" "$PORT" "$CA_PUB_HEX"

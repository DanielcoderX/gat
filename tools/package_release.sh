#!/usr/bin/env bash
# ============================================================================
# tools/package_release.sh - Gat Release Packaging Script (macOS / Linux)
# ============================================================================
set -euo pipefail

VERSION="${1:-v1.2.0}"
echo "=== Packaging Gat Toolchain Release ${VERSION} ==="

DIST_DIR="dist"
rm -rf "${DIST_DIR}"
mkdir -p "${DIST_DIR}"

# 1. Rebuild self-hosting native compiler and CLI
echo "[1/5] Compiling native compiler and CLI driver..."
./bin/gatc src/compiler.gat -o bin/gatc
./bin/gatc cli/gat.gat -o bin/gat

# 2. Cross-compile target binaries
echo "[2/5] Cross-compiling release binaries for Linux and Windows..."
./bin/gat build src/compiler.gat -o bin/gatc-linux-x64 --target=linux
./bin/gat build cli/gat.gat -o bin/gat-linux-x64 --target=linux

./bin/gat build src/compiler.gat -o bin/gatc-linux-arm64 --target=linux-arm64
./bin/gat build cli/gat.gat -o bin/gat-linux-arm64 --target=linux-arm64

./bin/gat build src/compiler.gat -o bin/gatc.exe --target=windows
./bin/gat build cli/gat.gat -o bin/gat.exe --target=windows

# 3. Package macOS Apple Silicon (ARM64)
echo "[3/5] Packaging macOS ARM64 release tarball..."
PKG_MACOS="gat-${VERSION}-macos-arm64"
mkdir -p "${DIST_DIR}/${PKG_MACOS}/bin"
cp bin/gat bin/gatc "${DIST_DIR}/${PKG_MACOS}/bin/"
chmod +x "${DIST_DIR}/${PKG_MACOS}/bin/"*
cp -r std docs examples README.md LICENSE "${DIST_DIR}/${PKG_MACOS}/"
tar -czf "${DIST_DIR}/${PKG_MACOS}.tar.gz" -C "${DIST_DIR}" "${PKG_MACOS}"
rm -rf "${DIST_DIR}/${PKG_MACOS}"

# 4. Package Linux x64 and ARM64
echo "[4/5] Packaging Linux x64 and ARM64 release tarballs..."
PKG_LINUX="gat-${VERSION}-linux-x64"
mkdir -p "${DIST_DIR}/${PKG_LINUX}/bin"
cp bin/gat-linux-x64 "${DIST_DIR}/${PKG_LINUX}/bin/gat"
cp bin/gatc-linux-x64 "${DIST_DIR}/${PKG_LINUX}/bin/gatc"
chmod +x "${DIST_DIR}/${PKG_LINUX}/bin/"*
cp -r std docs examples README.md LICENSE "${DIST_DIR}/${PKG_LINUX}/"
tar -czf "${DIST_DIR}/${PKG_LINUX}.tar.gz" -C "${DIST_DIR}" "${PKG_LINUX}"
rm -rf "${DIST_DIR}/${PKG_LINUX}"

PKG_ARM="gat-${VERSION}-linux-arm64"
mkdir -p "${DIST_DIR}/${PKG_ARM}/bin"
cp bin/gat-linux-arm64 "${DIST_DIR}/${PKG_ARM}/bin/gat"
cp bin/gatc-linux-arm64 "${DIST_DIR}/${PKG_ARM}/bin/gatc"
chmod +x "${DIST_DIR}/${PKG_ARM}/bin/"*
cp -r std docs examples README.md LICENSE "${DIST_DIR}/${PKG_ARM}/"
tar -czf "${DIST_DIR}/${PKG_ARM}.tar.gz" -C "${DIST_DIR}" "${PKG_ARM}"
rm -rf "${DIST_DIR}/${PKG_ARM}"

# 5. Package Windows x64
PKG_WIN="gat-${VERSION}-windows-x64"
mkdir -p "${DIST_DIR}/${PKG_WIN}/bin"
cp bin/gat.exe bin/gatc.exe "${DIST_DIR}/${PKG_WIN}/bin/"
cp -r std docs examples README.md LICENSE "${DIST_DIR}/${PKG_WIN}/"
(cd "${DIST_DIR}" && zip -rq "${PKG_WIN}.zip" "${PKG_WIN}")
rm -rf "${DIST_DIR}/${PKG_WIN}"

# 6. Generate Checksums
echo "[5/5] Generating SHA256 checksums..."
cd "${DIST_DIR}"
shasum -a 256 *.tar.gz *.zip > SHA256SUMS.txt
cd ..

echo "=== Release Packaging Complete! ==="
ls -lh "${DIST_DIR}"

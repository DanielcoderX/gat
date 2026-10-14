#!/usr/bin/env bash
# ============================================================================
# tools/bench.sh - Automated Gat Benchmark Harness
# ============================================================================
set -euo pipefail

echo "=== Running Gat Micro & Macro Benchmarks ==="

# 1. Compile benchmark binary
echo "[1/3] Compiling examples/bench_suite.gat..."
./bin/gat build examples/bench_suite.gat -o /tmp/gat_bench

# 2. Measure binary execution time
echo "[2/3] Executing compute & SIMD workloads..."
time /tmp/gat_bench

# 3. Cold startup overhead
echo "[3/3] Measuring startup overhead (20 iterations)..."
time for i in {1..20}; do /tmp/gat_bench >/dev/null; done

echo "=== Benchmark Complete! ==="

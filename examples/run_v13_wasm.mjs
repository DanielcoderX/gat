import fs from 'fs';

async function main() {
    const wasmPath = process.argv[2];
    if (!wasmPath) {
        console.error('Usage: node run_wasm_full.mjs <file.wasm>');
        process.exit(2);
    }
    const bytes = fs.readFileSync(wasmPath);

    if (!WebAssembly.validate(bytes)) {
        console.error('[FAIL] WebAssembly.validate returned false');
        process.exit(1);
    }
    console.log('[OK] WebAssembly.validate passed (' + bytes.length + ' bytes)');

    let memRef = null;
    const stdoutChunks = [];

    const wasiImports = {
        wasi_snapshot_preview1: {
            fd_write(fd, iovsPtr, iovsLen, nwrittenPtr) {
                const mem = new DataView(memRef.buffer);
                const u8 = new Uint8Array(memRef.buffer);
                let total = 0;
                for (let i = 0; i < iovsLen; i++) {
                    const ptr = mem.getUint32(iovsPtr + i * 8, true);
                    const len = mem.getUint32(iovsPtr + i * 8 + 4, true);
                    const slice = u8.slice(ptr, ptr + len);
                    if (fd === 1 || fd === 2) {
                        stdoutChunks.push(Buffer.from(slice));
                    }
                    total += len;
                }
                mem.setUint32(nwrittenPtr, total, true);
                return 0;
            }
        }
    };

    const { instance } = await WebAssembly.instantiate(bytes, wasiImports);
    memRef = instance.exports.memory;
    if (!memRef) {
        console.error('[FAIL] WASM module missing exported memory');
        process.exit(1);
    }

    if (typeof instance.exports._start === 'function') {
        instance.exports._start();
    } else if (typeof instance.exports.main === 'function') {
        const ret = instance.exports.main();
        if (ret !== 0n && ret !== 0) {
            console.error('[FAIL] main() returned', ret);
            process.exit(1);
        }
    } else {
        console.error('[FAIL] No _start or main export found');
        process.exit(1);
    }

    const stdoutText = Buffer.concat(stdoutChunks).toString('utf8');
    console.log('[WASI stdout]', JSON.stringify(stdoutText));
    const expected = 'wasm_ok:263:131:true\n';
    if (stdoutText !== expected) {
        console.error('[FAIL] Expected ' + JSON.stringify(expected) + ', got ' + JSON.stringify(stdoutText));
        process.exit(1);
    }
    console.log('[PASS] test_wasm_full');
}

main().catch((err) => {
    console.error('[FAIL]', err);
    process.exit(1);
});

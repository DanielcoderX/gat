#!/usr/bin/env node
// ============================================================================
// cli/repl.js - Interactive Read-Eval-Print Loop for Gat
// ============================================================================

const readline = require('readline');
const fs = require('fs');
const path = require('path');
const os = require('os');
const { spawnSync } = require('child_process');

function findGatBinary() {
    const root = path.resolve(__dirname, '..');
    const isWindows = process.platform === 'win32';
    const candidates = isWindows ? [
        path.join(root, 'bin', 'gat.exe'),
        path.join(root, 'bin', 'gatc.exe')
    ] : [
        path.join(root, 'bin', 'gat'),
        path.join(root, 'bin', 'gatc')
    ];
    for (const c of candidates) {
        if (fs.existsSync(c)) return c;
    }
    return 'gat';
}

const GAT_BIN = findGatBinary();

console.log("\x1b[1;36mGat Interactive REPL v1.1.0\x1b[0m");
console.log("Type statements or expressions. Enter ':help' for commands, ':exit' to quit.\n");

const rl = readline.createInterface({
    input: process.stdin,
    output: process.stdout,
    prompt: '\x1b[32mgat>\x1b[0m '
});

let accumulatedLines = [];
let accumulatedDefs = [];
let accumulatedStmts = [];

function isExpression(code) {
    const trimmed = code.trim();
    if (trimmed.startsWith('let ') || trimmed.startsWith('fn ') || 
        trimmed.startsWith('struct ') || trimmed.startsWith('class ') ||
        trimmed.startsWith('enum ') || trimmed.startsWith('import ') ||
        trimmed.startsWith('for ') || trimmed.startsWith('while ') ||
        trimmed.startsWith('if ')) {
        return false;
    }
    return !trimmed.endsWith(';');
}

function evaluate(code) {
    const tmpDir = os.tmpdir();
    const tmpFile = path.join(tmpDir, `gat_repl_${Date.now()}.gat`);

    let src = "";
    // Include accumulated top-level definitions
    for (const def of accumulatedDefs) {
        src += def + "\n";
    }

    const trimmed = code.trim();
    if (trimmed.startsWith('fn ') || trimmed.startsWith('async fn') || trimmed.startsWith('struct ') || trimmed.startsWith('class ') || trimmed.startsWith('enum ') || trimmed.startsWith('import ')) {
        accumulatedDefs.push(trimmed);
        console.log("\x1b[90m(defined)\x1b[0m");
        return;
    }

    let mainBody = "";
    for (const s of accumulatedStmts) {
        mainBody += "    " + s + "\n";
    }

    if (isExpression(trimmed)) {
        src += `\nfn main() -> i64 {\n${mainBody}    print(${trimmed}, "\\n");\n    return 0;\n}\n`;
    } else {
        src += `\nfn main() -> i64 {\n${mainBody}    ${trimmed}\n    return 0;\n}\n`;
    }

    fs.writeFileSync(tmpFile, src);
    const res = spawnSync(GAT_BIN, ['run', tmpFile], { encoding: 'utf8' });

    try { fs.unlinkSync(tmpFile); } catch (e) {}

    if (res.status === 0) {
        if (!isExpression(trimmed)) {
            accumulatedStmts.push(trimmed);
        }
        if (res.stdout) {
            // Filter out macho compiler debug logs if any
            const lines = res.stdout.split('\n').filter(l => !l.startsWith('[macho]'));
            const out = lines.join('\n').trim();
            if (out.length > 0) {
                console.log(out);
            }
        }
    } else {
        if (res.stderr) {
            console.error("\x1b[31m" + res.stderr.trim() + "\x1b[0m");
        }
        if (res.stdout) {
            const lines = res.stdout.split('\n').filter(l => !l.startsWith('[macho]'));
            const out = lines.join('\n').trim();
            if (out.length > 0) {
                console.error("\x1b[31m" + out + "\x1b[0m");
            }
        }
    }
}

rl.prompt();

rl.on('line', (line) => {
    const trimmed = line.trim();
    if (trimmed === ':exit' || trimmed === ':quit' || trimmed === ':q') {
        process.exit(0);
    }
    if (trimmed === ':help' || trimmed === ':h') {
        console.log("\nREPL Commands:");
        console.log("  :help, :h      Show this help message");
        console.log("  :clear, :c     Clear accumulated top-level definitions");
        console.log("  :exit, :quit   Exit REPL\n");
        rl.prompt();
        return;
    }
    if (trimmed === ':clear' || trimmed === ':c') {
        accumulatedDefs = [];
        accumulatedStmts = [];
        console.log("\x1b[90m(context cleared)\x1b[0m");
        rl.prompt();
        return;
    }
    if (trimmed.length === 0) {
        rl.prompt();
        return;
    }

    accumulatedLines.push(line);
    const fullSnippet = accumulatedLines.join('\n');

    // Count open braces
    let openCount = 0;
    for (const ch of fullSnippet) {
        if (ch === '{') openCount++;
        if (ch === '}') openCount--;
    }

    if (openCount > 0) {
        rl.setPrompt('...  ');
        rl.prompt();
        return;
    }

    rl.setPrompt('\x1b[32mgat>\x1b[0m ');
    accumulatedLines = [];
    evaluate(fullSnippet);
    rl.prompt();
});

rl.on('close', () => {
    console.log('\nBye!');
    process.exit(0);
});

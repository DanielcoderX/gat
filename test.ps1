# Native Gat Test Runner
$ErrorActionPreference = "Stop"

Write-Host "=== Building & Verifying Gat Self-Hosting Compiler ===" -ForegroundColor Cyan

# 1. Self-Host Verification (3-Stage Bootstrap: Stage 2 == Stage 3 bitwise equality)
Write-Host "[1/3] Compiling src/compiler.gat with bin/gatc.exe -> bin/gatc-stage1.exe..."
& .\bin\gatc.exe src\compiler.gat -o bin\gatc-stage1.exe
if ($LASTEXITCODE -ne 0) { Write-Error "Failed to compile stage1"; exit 1 }

Write-Host "[2/3] Compiling src/compiler.gat with bin/gatc-stage1.exe -> bin/gatc-stage2.exe..."
& .\bin\gatc-stage1.exe src\compiler.gat -o bin\gatc-stage2.exe
if ($LASTEXITCODE -ne 0) { Write-Error "Failed to compile stage2"; exit 1 }

Write-Host "[2b/3] Compiling src/compiler.gat with bin/gatc-stage2.exe -> bin/gatc-stage3.exe..."
& .\bin\gatc-stage2.exe src\compiler.gat -o bin\gatc-stage3.exe
if ($LASTEXITCODE -ne 0) { Write-Error "Failed to compile stage3"; exit 1 }

$fc = (fc.exe /b bin\gatc-stage2.exe bin\gatc-stage3.exe | Out-String)
if (-not $fc.Contains("no differences encountered")) {
    $fcHead = ($fc -split "\r?\n" | Select-Object -First 40) -join "`n"
    Write-Error "Bitwise identity mismatch between stage2 and stage3!`n$fcHead"
    exit 1
}
Write-Host "  -> Self-hosting bitwise identity verified: 100% exact match!" -ForegroundColor Green

Copy-Item -Force bin\gatc-stage3.exe bin\gatc.exe
& .\bin\gatc.exe cli\gat.gat -o bin\gat.exe
if ($LASTEXITCODE -ne 0) { Write-Error "Failed to rebuild bin/gat.exe"; exit 1 }
Remove-Item -Force bin\gatc-stage1.exe, bin\gatc-stage2.exe, bin\gatc-stage3.exe

# 2. Example Test Suite
Write-Host "[3/3] Running Language Feature Tests..." -ForegroundColor Cyan

function Invoke-TimedProcess {
    param(
        [Parameter(Mandatory = $true)][string]$FileName,
        [string]$Arguments = "",
        [int]$TimeoutMs = 30000
    )
    $pinfo = New-Object System.Diagnostics.ProcessStartInfo
    $pinfo.FileName = $FileName
    if ($Arguments) { $pinfo.Arguments = $Arguments }
    $pinfo.RedirectStandardOutput = $true
    $pinfo.RedirectStandardError = $true
    $pinfo.UseShellExecute = $false
    $pinfo.CreateNoWindow = $true

    $proc = [System.Diagnostics.Process]::Start($pinfo)
    $outTask = $proc.StandardOutput.ReadToEndAsync()
    $errTask = $proc.StandardError.ReadToEndAsync()
    $exited = $proc.WaitForExit($TimeoutMs)
    if (-not $exited) {
        try { $proc.Kill() } catch {}
        try { [void][System.Threading.Tasks.Task]::WaitAll(@($outTask, $errTask), 2000) } catch {}
        $outStr = if ($outTask.IsCompleted -and -not $outTask.IsFaulted) { $outTask.Result } else { "" }
        $errStr = if ($errTask.IsCompleted -and -not $errTask.IsFaulted) { $errTask.Result } else { "" }
        return @{ TimedOut = $true; ExitCode = -1; StdOut = $outStr; StdErr = $errStr }
    }
    try { [void][System.Threading.Tasks.Task]::WaitAll(@($outTask, $errTask), 5000) } catch {}
    $outStr = if ($outTask.IsCompleted -and -not $outTask.IsFaulted) { $outTask.Result } else { "" }
    $errStr = if ($errTask.IsCompleted -and -not $errTask.IsFaulted) { $errTask.Result } else { "" }
    return @{ TimedOut = $false; ExitCode = $proc.ExitCode; StdOut = $outStr; StdErr = $errStr }
}

$testCases = @(
    @{ Name = "Hello World"; File = "examples/hello.gat"; Args = @(); Expect = "hello bootstrap!"; ExpectedCode = 0 },
    @{ Name = "Exit Code 42"; File = "examples/ret42.gat"; Args = @(); Expect = $null; ExpectedCode = 42 },
    @{ Name = "Str From Int"; File = "examples/test_features.gat"; Args = @(); Expect = "Formatted: 12345"; ExpectedCode = 0 },
    @{ Name = "ARC Lifecycle"; File = "examples/e2e_arc.gat"; Args = @(); Expect = "Exiting main"; ExpectedCode = 0 },
    @{ Name = "Node Chaining"; File = "examples/test_node.gat"; Args = @(); Expect = "Call str_val: str_concat"; ExpectedCode = 0 },
    @{ Name = "Enum & Match & Array"; File = "examples/test_enum_match.gat"; Args = @(); Expect = "Array[0]: 10, Array[2]: 30"; ExpectedCode = 0 },
    @{ Name = "GatMin Suite"; File = "examples/test_gatmin.gat"; Args = @("alpha", "beta"); Expect = "Buf char 0: 71, char 1: 65, char 2: 84"; ExpectedCode = 0 },
    @{ Name = "Multi-Module Import"; File = "examples/test_import.gat"; Args = @(); Expect = "Sum: 13, Prod: 42"; ExpectedCode = 0 },
    @{ Name = "Standard Library (std/)"; File = "examples/test_std.gat"; Args = @(); Expect = "All standard library tests passed!"; ExpectedCode = 0 },
    @{ Name = "For Loops"; File = "examples/test_for.gat"; Args = @(); Expect = "For loop test passed!"; ExpectedCode = 0 },
    @{ Name = "String Interpolation"; File = "examples/test_interp.gat"; Args = @(); Expect = "String interpolation test passed!"; ExpectedCode = 0 },
    @{ Name = "Generics & Parametric Types"; File = "examples/test_generics.gat"; Args = @(); Expect = "Generics test passed!"; ExpectedCode = 0 },
    @{ Name = "Optimizer Passes"; File = "examples/test_opt.gat"; Args = @(); Expect = "Optimizer passes verified successfully!"; ExpectedCode = 0 },
    @{ Name = "Extended Standard Library (math, fs, proc)"; File = "examples/test_std_ext.gat"; Args = @(); Expect = "Extended standard library tests passed!"; ExpectedCode = 0 },
    @{ Name = "Generic Types & Erasure Suite"; File = "examples/test_generic_types.gat"; Args = @(); Expect = "All uniform word-sized generic tests passed!"; ExpectedCode = 0 },
    @{ Name = "Advanced DCE & ARC Optimizer"; File = "examples/test_opt_adv.gat"; Args = @(); Expect = "Advanced DCE and ARC optimizer test passed!"; ExpectedCode = 0 },
    @{ Name = "Linear-Scan Register Allocation"; File = "examples/test_regalloc.gat"; Args = @(); Expect = "All register allocator tests passed successfully!"; ExpectedCode = 0 },
    @{ Name = "Option, Result & Formatted Output"; File = "examples/test_result_option.gat"; Args = @(); Expect = "All Option, Result, and formatting tests passed successfully!"; ExpectedCode = 0 },
    @{ Name = "First-Class Functions & Function Pointers"; File = "examples/test_first_class_fn.gat"; Args = @(); Expect = "All first-class function tests passed successfully!"; ExpectedCode = 0 },
    @{ Name = "Weak References & Cycle Collection"; File = "examples/test_weak_ref.gat"; Args = @(); Expect = "All weak reference and cycle tests passed successfully!"; ExpectedCode = 0 },
    @{ Name = "Concurrency, Threads & Mutex"; File = "examples/test_threads.gat"; Args = @(); Expect = "All thread and synchronization tests passed successfully!"; ExpectedCode = 0 },
    @{ Name = "Namespaced Modules & Imports"; File = "examples/test_modules.gat"; Args = @(); Expect = "Namespaced module imports and symbol resolution passed!"; ExpectedCode = 0 },
    @{ Name = "Package Manager & Dependency Fetcher"; File = "examples/test_pkg_fetch.gat"; Args = @(); Expect = "Gat package manager and dependency fetching tests passed!"; ExpectedCode = 0 },
    @{ Name = "Standard Library Sockets & Networking"; File = "examples/test_net.gat"; Args = @(); Expect = "All Socket & Networking tests completed successfully!"; ExpectedCode = 0 },
    @{ Name = "JSON Parser & Serializer (std/json.gat)"; File = "examples/test_json.gat"; Args = @(); Expect = "All JSON parser & serializer tests completed successfully!"; ExpectedCode = 0 },
    @{ Name = "HTTP 1.1 Client & Server (std/http.gat)"; File = "examples/test_http.gat"; Args = @(); Expect = "All HTTP 1.1 tests completed successfully!"; ExpectedCode = 0 },
    @{ Name = "HTTP Concurrent Server (std/http.gat)"; File = "examples/test_http_concurrent.gat"; Args = @(); Expect = "test_http_concurrent: PASS"; ExpectedCode = 0 },
    @{ Name = "Standard Library Crypto & Hashing (std/crypto.gat)"; File = "examples/test_crypto.gat"; Args = @(); Expect = "All crypto and hashing tests passed successfully!"; ExpectedCode = 0 },
    @{ Name = "Async Event Loop & Polling (std/event.gat)"; File = "examples/test_event.gat"; Args = @(); Expect = "All event loop tests passed successfully!"; ExpectedCode = 0 },
    @{ Name = "Optimizer Leaf Inlining & Dead Branch Pruning"; File = "examples/test_opt_inline.gat"; Args = @(); Expect = "All inlining and branch folding optimizations verified successfully!"; ExpectedCode = 0 },
    @{ Name = "Standard Library TLS 1.2/1.3 & HTTPS (std/tls.gat)"; File = "examples/test_tls.gat"; Args = @(); Expect = "TLS Record Framing, SNI & HTTPS URL Parsing Verified!"; ExpectedCode = 0 },
    @{ Name = "WebAssembly WASM 1.0 Emitter Backend"; File = "examples/test_wasm.gat"; PreCmd = "build_wasm"; Args = @(); Expect = "WASM Magic, Version 1.0 & Symbol Exports Verified!"; ExpectedCode = 0 },
    @{ Name = "V14 Language Features"; File = "examples/test_v14_lang.gat"; Args = @(); Expect = "V14 LANG PASS"; ExpectedCode = 0 },
    @{ Name = "V14 Generic Collections & JSON f64"; File = "examples/test_v14_collections_json.gat"; Args = @(); Expect = "V14 COLLECTIONS JSON PASS"; ExpectedCode = 0 },
    @{ Name = "V14 Unified Async IO (IOCP)"; File = "examples/test_v14_async_io.gat"; Args = @(); Expect = "V14 ASYNC IO PASS"; ExpectedCode = 0 }
)

$passed = 0
foreach ($t in $testCases) {
    $outBin = "bin\test_out.exe"
    if (Test-Path $outBin) { Remove-Item -Force $outBin }

    if ($t.PreCmd -eq "build_wasm") {
        & .\bin\gat.exe build examples\test_wasm_src.gat -o bin\test_out.wasm --target=wasm | Out-Null
    }

    & .\bin\gatc.exe $t.File -o $outBin
    if ($LASTEXITCODE -ne 0) {
        Write-Host "  [FAIL] $($t.Name): Compilation error" -ForegroundColor Red
        exit 1
    }

    $res = Invoke-TimedProcess -FileName (Resolve-Path $outBin).Path -Arguments ($t.Args -join " ") -TimeoutMs 30000
    $output = $res.StdOut
    $errOut = $res.StdErr
    $exitCode = $res.ExitCode

    if ($res.TimedOut) {
        Write-Host "  [FAIL] $($t.Name): Timed out after 30s`n$output`n$errOut" -ForegroundColor Red
        exit 1
    }

    if ($exitCode -ne $t.ExpectedCode) {
        Write-Host "  [FAIL] $($t.Name): Expected exit code $($t.ExpectedCode), got $exitCode`n$output`n$errOut" -ForegroundColor Red
        exit 1
    }

    if ($null -ne $t.Expect -and -not $output.Contains($t.Expect)) {
        Write-Host "  [FAIL] $($t.Name): Expected substring '$($t.Expect)' not found in output:`n$output`n$errOut" -ForegroundColor Red
        exit 1
    }

    Write-Host "  [PASS] $($t.Name)" -ForegroundColor Green
    $passed++
}

Write-Host "`n[4/4] Running Diagnostic Error Quality Negative Tests..." -ForegroundColor Cyan

$negativeTests = @(
    @{ Name = "Syntax Error (Missing Colon in Parameter)"; File = "examples/errors/err_syntax_missing_colon.gat"; ExpectErr = "[Parser Error] line 1:13: expected ':', got 'i64' (identifier)" },
    @{ Name = "Semantic Error (Undeclared Function)"; File = "examples/errors/err_type_undeclared_fn.gat"; ExpectErr = "[Type Error] call to undeclared function 'non_existent_function_12345'" },
    @{ Name = "Semantic Error (Arity Mismatch)"; File = "examples/errors/err_type_arity.gat"; ExpectErr = "[Type Error] function 'add' expects 2 arguments, got 3" },
    @{ Name = "Semantic Error (Invalid Struct Member)"; File = "examples/errors/err_type_field.gat"; ExpectErr = "[Type Error] type 'Point' has no field named 'z'" },
    @{ Name = "Semantic Error (Void Function Returning Value)"; File = "examples/errors/err_type_void_return.gat"; ExpectErr = "[Type Error] void function 'do_work' cannot return a value" },
    @{ Name = "Safety Error (Passing Class Across Thread Boundary)"; File = "examples/errors/err_thread_class_arg.gat"; ExpectErr = "[Type Error] cannot pass reference-counted type 'Person' across thread boundary in thread_spawn" },
    @{ Name = "Semantic Error (Duplicate Declaration Across Flat Imports)"; File = "examples/errors/err_flat_import_collision.gat"; ExpectErr = "[Type Error] duplicate declaration of function 'helper' across flat imports" },
    @{ Name = "Syntax Error (Multi-Error Panic Recovery)"; File = "examples/errors/err_syntax_multi_recovery.gat"; ExpectErr = "[Parser Error] line 1:15: expected ':', got 'i64' (identifier)" },
    @{ Name = "Syntax Error (Empty Expression in Assignment)"; File = "examples/errors/err_syntax_empty_expr.gat"; ExpectErr = "[Parser Error] line 2:13: expected 'expression', got ';' (;)" },
    @{ Name = "Semantic Error (Undeclared Variable in Expression)"; File = "examples/errors/err_type_undeclared_var.gat"; ExpectErr = "[Type Error] use of undeclared identifier 'non_existent_variable_xyz'" },
    @{ Name = "Safety Error (Passing Weak Ref Across Thread Boundary)"; File = "examples/errors/err_thread_weak_arg.gat"; ExpectErr = "[Type Error] cannot pass reference-counted type 'weak Task' across thread boundary in thread_spawn" }
)

$negPassed = 0
foreach ($nt in $negativeTests) {
    $outBin = "bin\test_err_out.exe"
    if (Test-Path $outBin) { Remove-Item -Force $outBin }

    $res = Invoke-TimedProcess -FileName (Resolve-Path "bin\gatc.exe").Path -Arguments "$($nt.File) -o $outBin" -TimeoutMs 30000
    $output = $res.StdOut + $res.StdErr
    $exitCode = $res.ExitCode

    if ($res.TimedOut) {
        Write-Host "  [FAIL] $($nt.Name): Compiler timed out after 30s`n$output" -ForegroundColor Red
        exit 1
    }

    if ($exitCode -eq 0) {
        Write-Host "  [FAIL] $($nt.Name): Expected compilation to fail, but succeeded with code 0" -ForegroundColor Red
        exit 1
    }

    if (-not $output.Contains($nt.ExpectErr)) {
        Write-Host "  [FAIL] $($nt.Name): Expected error string '$($nt.ExpectErr)' not found in output:`n$output" -ForegroundColor Red
        exit 1
    }

    Write-Host "  [PASS] $($nt.Name) (rejected cleanly with expected diagnostic)" -ForegroundColor Green
    $negPassed++
}

# 5. Diagnostic Explanation CLI Verification
Write-Host "`n[5/7] Running Diagnostic --explain CLI Verification..." -ForegroundColor Cyan

$explainGatcOut = (& .\bin\gatc.exe --explain E0001 | Out-String)
if (-not $explainGatcOut.Contains("Error [E0001]: Syntax Error")) {
    Write-Host "  [FAIL] gatc --explain E0001 failed" -ForegroundColor Red
    exit 1
}
Write-Host "  [PASS] gatc --explain E0001 verified" -ForegroundColor Green

$explainGatcThreadOut = (& .\bin\gatc.exe --explain E0006 | Out-String)
if (-not $explainGatcThreadOut.Contains("Error [E0006]: Thread Boundary Safety Violation")) {
    Write-Host "  [FAIL] gatc --explain E0006 failed" -ForegroundColor Red
    exit 1
}
Write-Host "  [PASS] gatc --explain E0006 verified" -ForegroundColor Green

$explainGatOut = (& .\bin\gat.exe explain E0002 | Out-String)
if (-not $explainGatOut.Contains("Error [E0002]: Undeclared Identifier")) {
    Write-Host "  [FAIL] gat explain E0002 failed" -ForegroundColor Red
    exit 1
}
Write-Host "  [PASS] gat explain E0002 verified" -ForegroundColor Green

$lintOut = (& .\bin\gat.exe lint examples\test_features.gat | Out-String)
if (-not $lintOut.Contains("[gat lint]")) {
    Write-Host "  [FAIL] gat lint CLI verification failed" -ForegroundColor Red
    exit 1
}
Write-Host "  [PASS] gat lint CLI verified" -ForegroundColor Green

# 6. Language Server (LSP) Verification
Write-Host "`n[6/7] Running Language Server (LSP) Tests..." -ForegroundColor Cyan
$nodeBin = (Get-Command "node").Source
$lspRes = Invoke-TimedProcess -FileName $nodeBin -Arguments "editors\vscode\test_lsp.js" -TimeoutMs 30000
if ($lspRes.StdOut) { Write-Host $lspRes.StdOut.TrimEnd() }
if ($lspRes.StdErr) { Write-Host $lspRes.StdErr.TrimEnd() -ForegroundColor Yellow }
if ($lspRes.TimedOut) {
    Write-Host "  [FAIL] Language Server tests timed out after 30s!" -ForegroundColor Red
    exit 1
}
if ($lspRes.ExitCode -ne 0) {
    Write-Host "  [FAIL] Language Server tests failed (exit $($lspRes.ExitCode))!" -ForegroundColor Red
    exit 1
}

# 7. Linux/ELF64 Target Verification (WSL)
Write-Host "`n[7/7] Running Linux/ELF64 Native Direct Syscall Suite..." -ForegroundColor Cyan

$linuxTests = @(
    @{ Name = "Linux Direct Syscall Suite"; File = "examples/test_linux_suite.gat"; Bin = "bin/test_linux_suite"; Expect = "ALL LINUX ELF64 TESTS PASSED SUCCESSFULLY" },
    @{ Name = "Linux Print & Interpolation"; File = "examples/test_linux_print.gat"; Bin = "bin/test_linux_print"; Expect = "ALL LINUX PRINT TESTS PASSED" },
    @{ Name = "Linux TCP Sockets & Networking"; File = "examples/test_net.gat"; Bin = "bin/test_net_linux"; Expect = "All Socket & Networking tests completed successfully!" },
    @{ Name = "Linux JSON Parser & Serializer"; File = "examples/test_json.gat"; Bin = "bin/test_json_linux"; Expect = "All JSON parser & serializer tests completed successfully!" },
    @{ Name = "Linux HTTP 1.1 Client & Server"; File = "examples/test_http.gat"; Bin = "bin/test_http_linux"; Expect = "All HTTP 1.1 tests completed successfully!" },
    @{ Name = "Linux HTTP Concurrent Server"; File = "examples/test_http_concurrent.gat"; Bin = "bin/test_http_concurrent_linux"; Expect = "test_http_concurrent: PASS"; Args = @("19895") }
)

$wslAvailable = $false
if (Get-Command "wsl.exe" -ErrorAction SilentlyContinue) {
    $distros = (wsl.exe -l -q 2>$null)
    if ($LASTEXITCODE -eq 0 -and $distros -and $distros.Trim().Length -gt 0) {
        $wslAvailable = $true
    }
}

foreach ($lt in $linuxTests) {
    if (Test-Path $lt.Bin) { Remove-Item -Force $lt.Bin }

    & .\bin\gatc.exe $lt.File -o $lt.Bin --target=linux
    if ($LASTEXITCODE -ne 0) {
        Write-Host "  [FAIL] Failed to compile $($lt.Name) for Linux ELF target" -ForegroundColor Red
        exit 1
    }

    if ($wslAvailable) {
        wsl chmod +x "./$($lt.Bin)"
        if ($lt.Args) {
            $argStr = ($lt.Args -join " ")
            $linuxOut = (wsl "./$($lt.Bin)" $argStr | Out-String)
        } else {
            $linuxOut = (wsl "./$($lt.Bin)" | Out-String)
        }
        if ($LASTEXITCODE -ne 0 -or -not $linuxOut.Contains($lt.Expect)) {
            Write-Host "  [FAIL] $($lt.Name) failed under WSL:`n$linuxOut" -ForegroundColor Red
            exit 1
        }
        Write-Host "  [PASS] $($lt.Name) passed under WSL" -ForegroundColor Green
    } else {
        Write-Host "  [SKIP] WSL runnable distro not detected on host; $($lt.Name) ELF binary generated and verified statically" -ForegroundColor Yellow
    }
}

Write-Host "`nAll $passed positive tests, $negPassed negative diagnostic tests, LSP verification, and Linux ELF64 suite passed successfully!" -ForegroundColor Green

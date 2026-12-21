# Runs the tigr_tensor checks: interpreter, strict native windows-x64, leak gate, and the
# ARM build-only gate (android-arm64 and android-armv7; nothing runs on a device).
#   powershell -NoProfile -ExecutionPolicy Bypass -File tests\run_tests.ps1 [-Daomai <daomai.exe>] [-RuntimeRoot <compiler>]
param([string]$Daomai = 'daomai', [string]$RuntimeRoot)
$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
Set-Location $root
$out = Join-Path $root ('work\test-' + [Guid]::NewGuid().ToString('N'))
New-Item -ItemType Directory -Force $out | Out-Null
$searchPaths = @('--path', '.')
if ($RuntimeRoot) {
    $searchPaths += @('--path', $RuntimeRoot)
}
$fail = 0
function Check([string]$name, [bool]$ok) {
    if ($ok) { Write-Host "ok   $name" } else { Write-Host "FAIL $name"; $script:fail++ }
}

& $Daomai run --strict --no-cache @searchPaths tests/test_tensor.tg | Out-Host
Check 'interpreter tests' ($LASTEXITCODE -eq 0)

& $Daomai build tests/test_tensor.tg @searchPaths --strict --no-cache -o "$out\test_tensor.exe" --target windows-x64 | Out-Host
Check 'native build' ($LASTEXITCODE -eq 0)
if ($LASTEXITCODE -eq 0) {
    & "$out\test_tensor.exe" | Out-Host
    Check 'native tests' ($LASTEXITCODE -eq 0)
}

& $Daomai build tests/leak_driver.tg @searchPaths --strict --no-cache --mem-stats -o "$out\leak.exe" --target windows-x64 | Out-Host
Check 'leak driver build' ($LASTEXITCODE -eq 0)
if ($LASTEXITCODE -eq 0) {
    $live = @()
    foreach ($n in 10, 1000) {
        # The runtime prints the mem line on stderr; cmd merges it into the captured text.
        $text = (cmd /c "`"$out\leak.exe`" $n 2>&1" | Out-String)
        $exitCode = $LASTEXITCODE
        Write-Host $text.Trim()
        if ($exitCode -eq 0 -and $text -match 'live=(\d+)' -and $text.Contains('open_buffers 0 open_tensors 0')) {
            $live += [int]$Matches[1]
        } else {
            $live += -1
        }
    }
    Check 'leak gate (live blocks equal for 10 and 1000 rounds)' ($live[0] -ge 0 -and $live[0] -eq $live[1])
}

foreach ($target in 'android-arm64', 'android-armv7') {
    foreach ($entry in 'test_tensor', 'leak_driver') {
        & $Daomai build "tests/$entry.tg" @searchPaths --strict --no-cache --target $target -o "$out\$entry-$target" | Out-Host
        Check "ARM-BUILD-GATE $entry $target" ($LASTEXITCODE -eq 0)
    }
}

Write-Host "Artifacts saved in $out"
if ($fail -gt 0) { Write-Host "FAILED: $fail check(s)"; exit 1 }
Write-Host 'all checks passed'

# Runs the tigr_tensor checks: interpreter, strict native windows-x64, leak gate, and the
# ARM build-only gate (android-arm64 and android-armv7; nothing runs on a device).
#   powershell -NoProfile -ExecutionPolicy Bypass -File tests\run_tests.ps1 [-Daomai <daomai.exe>]
param([string]$Daomai = 'daomai')
$root = Split-Path -Parent $PSScriptRoot
Set-Location $root
$out = Join-Path ([IO.Path]::GetTempPath()) ('tigr-tensor-' + [Guid]::NewGuid().ToString('N'))
New-Item -ItemType Directory -Force $out | Out-Null
$fail = 0
function Check([string]$name, [bool]$ok) {
    if ($ok) { Write-Host "ok   $name" } else { Write-Host "FAIL $name"; $script:fail++ }
}

& $Daomai run --path . tests/test_tensor.tg | Out-Host
Check 'interpreter tests' ($LASTEXITCODE -eq 0)

& $Daomai build tests/test_tensor.tg --path . --strict -o "$out\test_tensor.exe" --target windows-x64 | Out-Host
Check 'native build' ($LASTEXITCODE -eq 0)
& "$out\test_tensor.exe" | Out-Host
Check 'native tests' ($LASTEXITCODE -eq 0)

& $Daomai build tests/leak_driver.tg --path . --strict --mem-stats -o "$out\leak.exe" --target windows-x64 | Out-Host
Check 'leak driver build' ($LASTEXITCODE -eq 0)
$live = @()
foreach ($n in 10, 1000) {
    # The runtime prints the mem line on stderr; cmd merges it into the captured text.
    $text = (cmd /c "`"$out\leak.exe`" $n 2>&1" | Out-String)
    Write-Host $text.Trim()
    if ($text -match 'live=(\d+)') { $live += [int]$Matches[1] } else { $live += -1 }
}
Check 'leak gate (live blocks equal for 10 and 1000 rounds)' ($live[0] -ge 0 -and $live[0] -eq $live[1])

foreach ($target in 'android-arm64', 'android-armv7') {
    foreach ($entry in 'test_tensor', 'leak_driver') {
        & $Daomai build "tests/$entry.tg" --path . --strict --target $target -o "$out\$entry-$target" | Out-Host
        Check "ARM-BUILD-GATE $entry $target" ($LASTEXITCODE -eq 0)
    }
}

Remove-Item -Recurse -Force $out
if ($fail -gt 0) { Write-Host "FAILED: $fail check(s)"; exit 1 }
Write-Host 'all checks passed'

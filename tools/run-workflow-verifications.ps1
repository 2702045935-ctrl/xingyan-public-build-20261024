$ErrorActionPreference = "Stop"

$workflow = Join-Path $PSScriptRoot "..\.github\workflows\build-ios.yml"
$scripts = Select-String -Path $workflow `
    -Pattern 'python3 (tools/verify-[^ ]+\.py)' -AllMatches |
    ForEach-Object { $_.Matches } |
    ForEach-Object { $_.Groups[1].Value }

foreach ($script in $scripts) {
    & py $script
    if ($LASTEXITCODE -ne 0) {
        Write-Host "FAILED $script"
        exit 1
    }
}

Write-Host "ALL PASSED $($scripts.Count)"

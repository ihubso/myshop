# fix-p-business-id.ps1 — run from C:\Users\user\Downloads\myshop\js
$files = Get-ChildItem -Recurse -Filter *.js | Where-Object { $_.Name -ne "bundle.js" -and $_.Name -notlike "*.bak" }

foreach ($f in $files) {
    $content = Get-Content $f.FullName -Raw
    $lines = Get-Content $f.FullName
    $newLines = @()
    $changed = $false

    foreach ($line in $lines) {
        # Skip comment lines
        if ($line -match '^\s*//') {
            $newLines += $line
            continue
        }
        # Match "p_business_id: <value>," or "p_business_id: <value>"
        if ($line -match '^\s*p_business_id\s*:\s*[^,}\r\n]+,?\s*$') {
            Write-Host "REMOVED in $($f.Name): $line"
            $changed = $true
            continue
        }
        $newLines += $line
    }

    if ($changed) {
        Set-Content -Path $f.FullName -Value $newLines -Encoding UTF8
        Write-Host "  → Saved $($f.Name)"
    }
}
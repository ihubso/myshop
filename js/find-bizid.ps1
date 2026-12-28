# find-bizid.ps1
cd C:\Users\user\Downloads\myshop\js

Write-Host "`n=== 1. p_business_id in call sites ===" -ForegroundColor Cyan
Get-ChildItem -Recurse -Filter *.js |
  Select-String -Pattern "p_business_id" |
  Where-Object { $_.Path -notlike "*.bak" } |
  ForEach-Object {
    "{0}:{1}  {2}" -f (Split-Path $_.Path -Leaf), $_.LineNumber, $_.Line.Trim()
  }

Write-Host "`n=== 2. businessId: inline object field ===" -ForegroundColor Cyan
Get-ChildItem -Recurse -Filter *.js |
  Select-String -Pattern "businessId\s*:" |
  Where-Object { $_.Path -notlike "*.bak" } |
  ForEach-Object {
    "{0}:{1}  {2}" -f (Split-Path $_.Path -Leaf), $_.LineNumber, $_.Line.Trim()
  }

Write-Host "`n=== 3. business_id read from state/localStorage ===" -ForegroundColor Cyan
Get-ChildItem -Recurse -Filter *.js |
  Select-String -Pattern "currentUser\.business_id|currentUser\.businessId|localStorage\.getItem\(['""]businessId|localStorage\.getItem\(['""]business_id" |
  Where-Object { $_.Path -notlike "*.bak" } |
  ForEach-Object {
    "{0}:{1}  {2}" -f (Split-Path $_.Path -Leaf), $_.LineNumber, $_.Line.Trim()
  }

Write-Host "`n=== DONE ===" -ForegroundColor Green
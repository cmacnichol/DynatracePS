# Test script to verify Set-DynatraceHostMonitoringMode handles pipeline input correctly
# This demonstrates that each pipeline object is processed with its own MonitoringMode

Write-Host "`n=== Testing Set-DynatraceHostMonitoringMode Pipeline Behavior ===" -ForegroundColor Cyan
Write-Host "This test uses -WhatIf to show what would happen without making actual API calls`n" -ForegroundColor Yellow

# Test 1: Single scope, single mode (direct parameters)
Write-Host "Test 1: Direct parameter call with single scope" -ForegroundColor Green
Set-DynatraceHostMonitoringMode -Scope 'HOST-123' -MonitoringMode 'FULL_STACK' -WhatIf -Verbose

# Test 2: Multiple scopes, same mode (direct parameters)
Write-Host "`nTest 2: Direct parameter call with multiple scopes (same mode)" -ForegroundColor Green
Set-DynatraceHostMonitoringMode -Scope 'HOST-123', 'HOST-456' -MonitoringMode 'INFRA_ONLY' -WhatIf -Verbose

# Test 3: Pipeline with different modes per host
Write-Host "`nTest 3: Pipeline with DIFFERENT monitoring modes per host" -ForegroundColor Green
Write-Host "Expected: HOST-AAA gets FULL_STACK, HOST-BBB gets INFRA_ONLY, HOST-CCC gets DISCOVERY" -ForegroundColor Yellow

[PSCustomObject]@{Scope = 'HOST-AAA'; MonitoringMode = 'FULL_STACK' },
[PSCustomObject]@{Scope = 'HOST-BBB'; MonitoringMode = 'INFRA_ONLY' },
[PSCustomObject]@{Scope = 'HOST-CCC'; MonitoringMode = 'DISCOVERY' } | 
Set-DynatraceHostMonitoringMode -WhatIf -Verbose

# Test 4: Pipeline with object containing multiple scopes
Write-Host "`nTest 4: Pipeline object with multiple scopes (same mode)" -ForegroundColor Green
Write-Host "Expected: Both HOST-DDD and HOST-EEE get FULL_STACK" -ForegroundColor Yellow

[PSCustomObject]@{Scope = @('HOST-DDD', 'HOST-EEE'); MonitoringMode = 'FULL_STACK' } | 
Set-DynatraceHostMonitoringMode -WhatIf -Verbose

Write-Host "`n=== Tests Complete ===" -ForegroundColor Cyan
Write-Host "`nLook at the Verbose output above to confirm:" -ForegroundColor Yellow
Write-Host "  - Each pipeline object was processed separately" -ForegroundColor Yellow
Write-Host "  - Each scope was paired with the correct MonitoringMode" -ForegroundColor Yellow
Write-Host "`nNote: Hashtables @{} won't work - you MUST use [PSCustomObject]@{} for pipeline binding!" -ForegroundColor Red

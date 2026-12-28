Describe 'Set-DynatraceHostMonitoringMode' {

    BeforeAll {
        $projectRoot = Resolve-Path "$PSScriptRoot\..\.."

        function Get-DynatracePSConfig {
            [PSCustomObject]@{ EnvironmentID = 'testtenant' }
        }

        function Invoke-DynatraceAPIMethod {
            param(
                [Uri]$Uri,
                [string]$Method,
                [string]$Body,
                [hashtable]$Headers
            )
        }

        . "$projectRoot\DynatracePS\Public\Set-DynatraceHostMonitoringMode.ps1"
    }

    BeforeEach {
        $script:LastBody = $null
        $script:LastUri = $null
        $script:LastHeaders = $null
        Mock -CommandName Invoke-DynatraceAPIMethod -MockWith {
            param(
                [Uri]$Uri,
                [string]$Method,
                [string]$Body,
                [hashtable]$Headers
            )
            $script:LastBody = $Body
            $script:LastUri = $Uri
            $script:LastHeaders = $Headers
        }
    }

    It 'Builds payload for two pipeline objects with different modes' {
        $inputObjects = @(
            [PSCustomObject]@{ Scope = 'HOST-A'; MonitoringMode = 'FULL_STACK' }
            [PSCustomObject]@{ Scope = 'HOST-B'; MonitoringMode = 'INFRA_ONLY' }
        )

        $inputObjects | Set-DynatraceHostMonitoringMode -Confirm:$false

        $script:LastUri | Should -Be 'https://testtenant.live.dynatrace.com/api/v2/settings/objects'
        $script:LastHeaders['Content-Type'] | Should -Be 'application/json; charset=utf-8'

        $payload = $script:LastBody | ConvertFrom-Json
        $payload.Count | Should -Be 2

        $payload[0].schemaId | Should -Be 'builtin:host.monitoring.mode'
        $payload[0].schemaVersion | Should -Be '1.3'
        $payload[0].scope | Should -Be 'HOST-A'
        $payload[0].value.monitoringMode | Should -Be 'FULL_STACK'

        $payload[1].schemaId | Should -Be 'builtin:host.monitoring.mode'
        $payload[1].schemaVersion | Should -Be '1.3'
        $payload[1].scope | Should -Be 'HOST-B'
        $payload[1].value.monitoringMode | Should -Be 'INFRA_ONLY'
    }

    It 'Builds payload for static input with multiple scopes' {
        Set-DynatraceHostMonitoringMode -Scope 'HOST-C', 'HOST-D' -MonitoringMode 'DISCOVERY' -Confirm:$false

        $script:LastUri | Should -Be 'https://testtenant.live.dynatrace.com/api/v2/settings/objects'
        $script:LastHeaders['Content-Type'] | Should -Be 'application/json; charset=utf-8'

        $payload = $script:LastBody | ConvertFrom-Json
        $payload.Count | Should -Be 2

        $payload[0].schemaId | Should -Be 'builtin:host.monitoring.mode'
        $payload[0].schemaVersion | Should -Be '1.3'
        $payload[0].scope | Should -Be 'HOST-C'
        $payload[0].value.monitoringMode | Should -Be 'DISCOVERY'

        $payload[1].schemaId | Should -Be 'builtin:host.monitoring.mode'
        $payload[1].schemaVersion | Should -Be '1.3'
        $payload[1].scope | Should -Be 'HOST-D'
        $payload[1].value.monitoringMode | Should -Be 'DISCOVERY'
    }
}

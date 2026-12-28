Describe 'Invoke-DynatraceQuery' {

    BeforeAll {
        # Import the module from source
        $ModulePath = Join-Path $PSScriptRoot '..\..\DynatracePS\DynatracePS.psm1'
        Import-Module $ModulePath -Force
    }

    It 'Should exist as a command' {
        Get-Command -Name 'Invoke-DynatraceQuery' -Module 'DynatracePS' | Should -Not -BeNullOrEmpty
    }

    It 'Should have a mandatory Query parameter' {
        $command = Get-Command -Name 'Invoke-DynatraceQuery'
        $queryParam = $command.Parameters['Query']
        $queryParam | Should -Not -BeNullOrEmpty
        $queryParam.Attributes.Where({ $_ -is [System.Management.Automation.ParameterAttribute] }).Mandatory | Should -Be $true
    }

    It 'Should have a RequestTimeoutMilliseconds parameter with default of 60000' {
        $command = Get-Command -Name 'Invoke-DynatraceQuery'
        $timeoutParam = $command.Parameters['RequestTimeoutMilliseconds']
        $timeoutParam | Should -Not -BeNullOrEmpty
    }

    It 'Should have an OutputAsJson switch parameter' {
        $command = Get-Command -Name 'Invoke-DynatraceQuery'
        $jsonParam = $command.Parameters['OutputAsJson']
        $jsonParam | Should -Not -BeNullOrEmpty
        $jsonParam.SwitchParameter | Should -Be $true
    }
}

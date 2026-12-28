function Set-DynatraceActiveEnvironment {
    <#
    .SYNOPSIS
        Set the active Dynatrace environment for the current session

    .DESCRIPTION
        Sets a module-scoped variable that determines which environment's
        credentials (Prod or PreProd) are used by all DynatracePS functions.
        Defaults to Prod on module import.

    .PARAMETER Environment
        The environment to activate. Valid values are 'Prod' and 'PreProd'.

    .EXAMPLE
        Set-DynatraceActiveEnvironment -Environment PreProd

        Switch all subsequent commands to use PreProd credentials

    .EXAMPLE
        Set-DynatraceActiveEnvironment -Environment Prod

        Switch back to Prod credentials
    #>

    [CmdletBinding()]
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseShouldProcessForStateChangingFunctions', '',
        Justification = 'This function only sets a module-scoped variable')]
    param(
        [Parameter(Mandatory)]
        [ValidateSet('Prod', 'PreProd')]
        [string]$Environment
    )

    $script:DynatraceEnvironment = $Environment
    Write-Verbose "[$($MyInvocation.MyCommand.Name)] Active environment set to: $Environment"
    Write-Output "Active Dynatrace environment set to: $Environment"
}

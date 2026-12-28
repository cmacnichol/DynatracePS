function Get-DynatraceActiveEnvironment {
    <#
    .SYNOPSIS
        Get the currently active Dynatrace environment

    .DESCRIPTION
        Returns the current active environment (Prod or PreProd) that
        all DynatracePS functions are using for credentials.

    .EXAMPLE
        Get-DynatraceActiveEnvironment

        Returns 'Prod' or 'PreProd'
    #>

    [CmdletBinding()]
    [OutputType([string])]
    param()

    if (-not $script:DynatraceEnvironment) {
        'Prod'
    }
    else {
        $script:DynatraceEnvironment
    }
}

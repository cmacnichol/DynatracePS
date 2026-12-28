function Get-DynatraceHostMonitoringMode {
    <#
    .SYNOPSIS
        Get the current monitoring mode for a Dynatrace host entity

    .DESCRIPTION
        Returns the monitoring mode, display name, and entity ID for one or more
        Dynatrace host entities. Accepts entity IDs from the pipeline by property name.

    .PARAMETER entityID
        The host entity ID (e.g. HOST-0000000000000003)

    .EXAMPLE
        Get-DynatraceHostMonitoringMode -entityID HOST-0000000000000003

    .EXAMPLE
        Get-DynatraceHost | Get-DynatraceHostMonitoringMode

    .EXAMPLE
        Get-DynatraceHost | Select-Object -First 5 | Get-DynatraceHostMonitoringMode

    .NOTES
        https://api.dynatrace.com/spec/#/
#>

    [CmdletBinding()]
    param(
        [Parameter(Mandatory, ValueFromPipelineByPropertyName, ValueFromPipeline)]
        [Alias('HostId', 'ScopeId')]
        [ValidateNotNullOrEmpty()]
        [string]$entityID
    )

    begin {
        Write-Verbose "[$($MyInvocation.MyCommand.Name)] Function started"
        Write-Debug "[$($MyInvocation.MyCommand.Name)] Function started"
    }

    process {
        Write-Verbose "[$($MyInvocation.MyCommand.Name)] Getting monitoring mode for $entityID"

        $entityProperties = Get-DynatraceEntityProperty -entityID $entityID

        [PSCustomObject]@{
            entityId       = $entityProperties.entityId
            displayName    = $entityProperties.displayName
            monitoringMode = $entityProperties.properties.monitoringMode
        }
    }
    end {
        Write-Verbose "[$($MyInvocation.MyCommand.Name)] Complete"
        Write-Debug "[$($MyInvocation.MyCommand.Name)] Complete"
    }
}

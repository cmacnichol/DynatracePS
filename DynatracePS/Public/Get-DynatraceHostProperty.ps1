function Get-DynatraceHostProperty {
    <#
    .SYNOPSIS
        Get properties for a host in Dynatrace environment

    .DESCRIPTION
        Get properties for a host in Dynatrace environment using the v2 API.
        Supports multiple ways to identify the host:
          - EntityId: Target by entity ID (accepts pipeline input)
          - EntityName: Target by host display name
        Only one of these may be used at a time.

        This is a convenience wrapper around Get-DynatraceEntityProperty that
        resolves host display names to entity IDs automatically.

    .PARAMETER EntityId
        The Dynatrace entity ID of the host (e.g. HOST-XXXXXXXXXXXX).
        Accepts pipeline input by property name.
        Cannot be combined with EntityName.

    .PARAMETER EntityName
        The display name of the host. The function resolves this to an entity ID
        via Get-DynatraceHost. Cannot be combined with EntityId.

    .PARAMETER OutputAsJson
        Output the properties as a JSON string.

    .EXAMPLE
        Get-DynatraceHostProperty -EntityId 'HOST-0000000000000002'

        Get properties for a specific host by entity ID

    .EXAMPLE
        Get-DynatraceHostProperty -EntityName 'web-server-01'

        Get properties for a host by display name

    .EXAMPLE
        Get-DynatraceHost -DisplayName 'web-server-01' | Get-DynatraceHostProperty

        Pipe a host from Get-DynatraceHost to get its properties

    .EXAMPLE
        Get-DynatraceHostProperty -EntityName 'web-server-01' -OutputAsJson

        Get properties as JSON for a host by display name

    .NOTES
        https://docs.dynatrace.com/docs/dynatrace-api/environment-api/entity-v2/get-entity
#>

    [CmdletBinding(DefaultParameterSetName = 'ById')]
    param(
        [Parameter(Mandatory, ParameterSetName = 'ById', ValueFromPipelineByPropertyName)]
        [Alias('id')]
        [ValidateNotNullOrEmpty()]
        [string]$EntityId,

        [Parameter(Mandatory, ParameterSetName = 'ByName')]
        [ValidateNotNullOrEmpty()]
        [string]$EntityName,

        [switch]$OutputAsJson
    )

    begin {
        Write-Verbose "[$($MyInvocation.MyCommand.Name)] Function started"
        Write-Debug "[$($MyInvocation.MyCommand.Name)] Function started"
    }

    process {
        # Resolve name to ID if needed
        if ($PSCmdlet.ParameterSetName -eq 'ByName') {
            $resolved = Get-DynatraceHost -DisplayName $EntityName
            if (-not $resolved) {
                Write-Error "Host with display name '$EntityName' not found"
                return
            }
            $EntityId = $resolved.entityId
            Write-Verbose "[$($MyInvocation.MyCommand.Name)] Resolved '$EntityName' to entity ID: $EntityId"
        }

        Write-Verbose "[$($MyInvocation.MyCommand.Name)] Getting properties for: $EntityId"

        $splatParameters = @{
            entityID     = $EntityId
            OutputAsJson = $OutputAsJson
        }
        Get-DynatraceEntityProperty @splatParameters
    }

    end {
        Write-Verbose "[$($MyInvocation.MyCommand.Name)] Complete"
        Write-Debug "[$($MyInvocation.MyCommand.Name)] Complete"
    }
}

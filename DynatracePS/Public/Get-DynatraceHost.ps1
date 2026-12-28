function Get-DynatraceHost {
    <#
    .SYNOPSIS
        Gets hosts in Dynatrace environment using DQL

    .DESCRIPTION
        Gets hosts in Dynatrace environment by querying the Dynatrace Grail
        data lakehouse via DQL. Can filter by DisplayName or EntityId,
        or returns all hosts when neither is specified.

    .PARAMETER DisplayName
        Filter hosts by display name. Uses exact match by default.
        Use -Match for partial, case-insensitive matching.

    .PARAMETER Match
        When used with -DisplayName, performs a partial case-insensitive match
        instead of an exact match. Can only be used with -DisplayName.

    .PARAMETER EntityId
        Filter hosts by entity ID (e.g. HOST-XXXXXXXXXXXX).

    .PARAMETER OutputAsJson
        Output the records as a JSON string. Cannot be used with -Raw.

    .PARAMETER Raw
        Return the full, unprocessed API response instead of just the host records.
        Cannot be used with -OutputAsJson.

    .EXAMPLE
        Get-DynatraceHost

        Get all hosts

    .EXAMPLE
        Get-DynatraceHost -DisplayName 'web-server-01'

        Get host with exact display name

    .EXAMPLE
        Get-DynatraceHost -DisplayName 'web' -Match

        Get all hosts whose name contains 'web'

    .EXAMPLE
        Get-DynatraceHost -EntityId 'HOST-0000000000000002'

        Get a specific host by entity ID

    .EXAMPLE
        Get-DynatraceHost -Raw

        Get all hosts and return the full API response

    .NOTES
        https://docs.dynatrace.com/docs/dynatrace-api/environment-api/grail/query
#>

    [CmdletBinding(DefaultParameterSetName = 'All')]
    param(
        [Parameter(ParameterSetName = 'ByDisplayName', ValueFromPipelineByPropertyName)]
        [Parameter(ParameterSetName = 'ByDisplayName_Raw', ValueFromPipelineByPropertyName)]
        [Parameter(ParameterSetName = 'ByDisplayName_Json', ValueFromPipelineByPropertyName)]
        [string]$DisplayName,

        [Parameter(ParameterSetName = 'ByDisplayName')]
        [Parameter(ParameterSetName = 'ByDisplayName_Raw')]
        [Parameter(ParameterSetName = 'ByDisplayName_Json')]
        [switch]$Match,

        [Parameter(ParameterSetName = 'ByEntityId', ValueFromPipelineByPropertyName)]
        [Parameter(ParameterSetName = 'ByEntityId_Raw', ValueFromPipelineByPropertyName)]
        [Parameter(ParameterSetName = 'ByEntityId_Json', ValueFromPipelineByPropertyName)]
        [Alias('Scope', 'HostId', 'ScopeId', 'id')]
        [string]$EntityId,

        [Parameter(Mandatory, ParameterSetName = 'All_Json')]
        [Parameter(Mandatory, ParameterSetName = 'ByDisplayName_Json')]
        [Parameter(Mandatory, ParameterSetName = 'ByEntityId_Json')]
        [switch]$OutputAsJson,

        [Parameter(Mandatory, ParameterSetName = 'All_Raw')]
        [Parameter(Mandatory, ParameterSetName = 'ByDisplayName_Raw')]
        [Parameter(Mandatory, ParameterSetName = 'ByEntityId_Raw')]
        [switch]$Raw
    )

    begin {
        Write-Verbose "[$($MyInvocation.MyCommand.Name)] Function started"
        Write-Debug "[$($MyInvocation.MyCommand.Name)] Function started"
    }

    process {
        $dqlQuery = 'fetch dt.entity.host'

        if ($DisplayName) {
            if ($Match) {
                $dqlQuery += " | filter contains(entity.name, `"$DisplayName`")"
                Write-Verbose "[$($MyInvocation.MyCommand.Name)] Partial match by DisplayName: $DisplayName"
            }
            else {
                $dqlQuery += " | filter entity.name == `"$DisplayName`""
                Write-Verbose "[$($MyInvocation.MyCommand.Name)] Exact match by DisplayName: $DisplayName"
            }
        }
        elseif ($EntityId) {
            $dqlQuery += " | filter id == `"$EntityId`""
            Write-Verbose "[$($MyInvocation.MyCommand.Name)] Filtering by EntityId: $EntityId"
        }

        Write-Verbose "[$($MyInvocation.MyCommand.Name)] DQL: $dqlQuery"

        # Add Default return properties
        $dqlQuery += " | fieldsAdd monitoringMode, hostGroupName, osType"

        $splatParameters = @{
            Query = $dqlQuery
        }
        $response = Invoke-DynatraceQuery @splatParameters

        if ($Raw) {
            $response
        }
        elseif ($OutputAsJson) {
            $response.result.records | ConvertTo-Json -Depth 10
        }
        else {
            $response.result.records
        }
    }
    end {
        Write-Verbose "[$($MyInvocation.MyCommand.Name)] Complete"
        Write-Debug "[$($MyInvocation.MyCommand.Name)] Complete"
    }
}

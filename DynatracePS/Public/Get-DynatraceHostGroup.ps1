function Get-DynatraceHostGroup {
    <#
    .SYNOPSIS
        Gets host groups in Dynatrace environment using DQL

    .DESCRIPTION
        Gets host groups in Dynatrace environment by querying the Dynatrace Grail
        data lakehouse via DQL. Can filter by DisplayName or EntityId,
        or returns all host groups when neither is specified.

    .PARAMETER DisplayName
        Filter host groups by display name. Uses exact match by default.
        Use -Match for partial, case-insensitive matching.

    .PARAMETER Match
        When used with -DisplayName, performs a partial case-insensitive match
        instead of an exact match. Can only be used with -DisplayName.

    .PARAMETER EntityId
        Filter host groups by entity ID (e.g. HOST_GROUP-XXXXXXXXXXXX).

    .PARAMETER OutputAsJson
        Output the records as a JSON string. Cannot be used with -Raw.

    .PARAMETER Raw
        Return the full, unprocessed API response instead of just the host group records.
        Cannot be used with -OutputAsJson.

    .EXAMPLE
        Get-DynatraceHostGroup

        Get all host groups

    .EXAMPLE
        Get-DynatraceHostGroup -DisplayName 'Production'

        Get host group with exact display name

    .EXAMPLE
        Get-DynatraceHostGroup -DisplayName 'prod' -Match

        Get all host groups whose name contains 'prod'

    .EXAMPLE
        Get-DynatraceHostGroup -EntityId 'HOST_GROUP-XXXXXXXXXXXX'

        Get a specific host group by entity ID

    .EXAMPLE
        Get-DynatraceHostGroup -Raw

        Get all host groups and return the full API response

    .NOTES
        https://docs.dynatrace.com/docs/dynatrace-api/environment-api/grail/query
#>

    [CmdletBinding()]
    param(
        [switch]$OutputAsJson,
        [switch]$Raw
    )

    begin {
        Write-Verbose "[$($MyInvocation.MyCommand.Name)] Function started"
        Write-Debug "[$($MyInvocation.MyCommand.Name)] Function started"
    }

    process {
        $dqlQuery = 'fetch dt.entity.host_group'

        Write-Verbose "[$($MyInvocation.MyCommand.Name)] DQL: $dqlQuery"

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

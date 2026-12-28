function Get-DynatraceEntityProperty {
    <#
    .SYNOPSIS
        Get all properties for a specified HOST entity in Dynatrace using DQL

    .DESCRIPTION
        Get all properties for a specified HOST entity in Dynatrace by querying
        the Grail data lakehouse via DQL using smartscapeNodes HOST.

        Filter by display name or entity ID. Only one may be specified at a time.
        Accepts pipeline input by property name, so you can pipe output from
        Get-DynatraceHost or other entity listing functions.

    .PARAMETER Name
        Filter by host display name (exact match in the smartscapeNodes query).

    .PARAMETER EntityId
        Filter by Dynatrace entity ID (e.g. HOST-0000000000000001).
        Accepts pipeline input by property name.

    .PARAMETER OutputAsJson
        Output the properties as a JSON string.

    .PARAMETER Raw
        Return the full, unprocessed API response instead of just the records.

    .EXAMPLE
        Get-DynatraceEntityProperty -Name 'sqlhost01.example.com'

        Get all properties for a host by display name

    .EXAMPLE
        Get-DynatraceEntityProperty -EntityId 'HOST-0000000000000001'

        Get all properties for a host by entity ID

    .EXAMPLE
        Get-DynatraceHost -DisplayName 'web-server-01' | Get-DynatraceEntityProperty

        Pipe a host from Get-DynatraceHost to get its properties

    .EXAMPLE
        Get-DynatraceEntityProperty -Name 'sqlhost01.example.com' -OutputAsJson

        Get host properties as a JSON string

    .NOTES
        https://docs.dynatrace.com/docs/dynatrace-api/environment-api/grail/query
#>

    [CmdletBinding(DefaultParameterSetName = 'ByName')]
    param(
        [Parameter(Mandatory, ParameterSetName = 'ByName')]
        [ValidateNotNullOrEmpty()]
        [Alias('displayname', 'HostName')]
        [string]$Name,

        [Parameter(Mandatory, ParameterSetName = 'ById', ValueFromPipelineByPropertyName, ValueFromPipeline)]
        [Alias('id', 'HostId', 'ScopeId')]
        [ValidateNotNullOrEmpty()]
        [string]$EntityId,

        [switch]$OutputAsJson,
        [switch]$Raw
    )

    begin {
        Write-Verbose "[$($MyInvocation.MyCommand.Name)] Function started"
        Write-Debug "[$($MyInvocation.MyCommand.Name)] Function started"
    }

    process {
        $dqlQuery = 'smartscapeNodes HOST'

        switch ($PSCmdlet.ParameterSetName) {
            'ByName' {
                $dqlQuery += " | filter name == `"$Name`""
                Write-Verbose "[$($MyInvocation.MyCommand.Name)] Filtering by Name: $Name"
            }
            'ById' {
                $dqlQuery += " | filter id == `"$EntityId`""
                Write-Verbose "[$($MyInvocation.MyCommand.Name)] Filtering by EntityId: $EntityId"
            }
        }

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

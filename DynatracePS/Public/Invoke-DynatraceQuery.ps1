function Invoke-DynatraceQuery {
    <#
    .SYNOPSIS
        Execute a DQL (Dynatrace Query Language) query against the Dynatrace Grail data lakehouse

    .DESCRIPTION
        Execute a DQL (Dynatrace Query Language) query against the Dynatrace Grail data lakehouse
        using the platform storage query API endpoint. Requires an access token with storage:query
        scope (and entities.read if querying entity data).

    .PARAMETER Query
        The DQL query string to execute

    .PARAMETER RequestTimeoutMilliseconds
        Timeout for query execution in milliseconds. Defaults to 60000 (60 seconds).

    .PARAMETER OutputAsJson
        Output the results as a JSON string

    .EXAMPLE
        Invoke-DynatraceQuery -Query 'fetch logs | limit 10'

        Execute a simple DQL query to fetch the 10 most recent log entries

    .EXAMPLE
        Invoke-DynatraceQuery -Query 'fetch dt.entity.host | fieldsAdd displayName, properties.monitoringMode' -OutputAsJson

        Fetch host entities with selected fields and output as JSON

    .EXAMPLE
        Invoke-DynatraceQuery -Query 'fetch logs | filter loglevel == "ERROR" | limit 50' -RequestTimeoutMilliseconds 120000

        Fetch error logs with a 2-minute timeout

    .NOTES
        https://docs.dynatrace.com/docs/dynatrace-api/environment-api/grail/query
        API token requires storage:query scope
        URL: https://{environment-id}.apps.dynatrace.com/platform/storage/query/v1/query:execute
#>

    [CmdletBinding()]
    param(
        [Parameter(Mandatory)]
        [string]$Query,
        [int]$RequestTimeoutMilliseconds = 60000,
        [switch]$OutputAsJson
    )

    begin {
        Write-Verbose "[$($MyInvocation.MyCommand.Name)] Function started"
        Write-Debug "[$($MyInvocation.MyCommand.Name)] Function started. PSBoundParameters: $($PSBoundParameters | Out-String)"

        $EnvironmentID = (Get-DynatracePSConfig).EnvironmentID

        $uri = "https://$EnvironmentID.apps.dynatrace.com/platform/storage/query/v1/query:execute"

        $Body = @{
            query                      = $Query
            requestTimeoutMilliseconds = $RequestTimeoutMilliseconds
        } | ConvertTo-Json -Depth 10

        Write-Verbose "[$($MyInvocation.MyCommand.Name)] $Uri"
    }

    process {
        $splatParameters = @{
            Uri               = $uri
            Method            = 'POST'
            Body              = $Body
            ContentType       = 'application/json'
            AuthorizationType = 'Bearer'
        }
        $output = Invoke-DynatraceAPIMethod @splatParameters

        if ($OutputAsJson) {
            $output | ConvertTo-Json -Depth 10
        }
        else {
            $output
        }
    }
    end {
        Write-Verbose "[$($MyInvocation.MyCommand.Name)] Complete"
        Write-Debug "[$($MyInvocation.MyCommand.Name)] Complete"
    }
}

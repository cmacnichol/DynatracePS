function Get-DynatraceTag {
    <#
    .SYNOPSIS
        Get tags for entities in Dynatrace environment using the v2 API

    .DESCRIPTION
        Get tags for entities in Dynatrace environment using the v2 API.
        Supports multiple ways to specify which entities to read tags from:
          - EntitySelector: Raw entity selector string for full control
          - EntityType: Query by entity type (e.g. HOST, HOST_GROUP)
          - EntityId: Query by one or more entity IDs (accepts pipeline input)
          - EntityName: Query by entity display name
        Only one of these may be used at a time.
        Optionally supports timeframe filtering with From and To parameters.

    .PARAMETER EntitySelector
        The entity selector string that specifies which entities to read tags from.
        Max length: 2000 characters. Cannot be combined with EntityType, EntityId, or EntityName.

        You must specify exactly one of the following base criteria:
          - Entity type:   type("HOST")
          - Entity ID:     entityId("id-1","id-2")

        Optional criteria include tag(), mzId(), mzName(), entityName.equals(),
        entityName.startsWith(), healthState(), firstSeenTms, and relationships.

        Separate multiple criteria with commas. Example:
          type("HOST"),healthState("HEALTHY")

    .PARAMETER EntityType
        The entity type to query tags for (e.g. HOST, HOST_GROUP, SERVICE).
        Cannot be combined with EntitySelector, EntityId, or EntityName.

    .PARAMETER EntityId
        One or more Dynatrace entity IDs to query tags for.
        Accepts pipeline input by property name. Cannot be combined with
        EntitySelector, EntityType, or EntityName.

    .PARAMETER EntityName
        The entity display name to query tags for. Must be used together with
        EntityType when using the EntityName parameter set.
        Cannot be combined with EntitySelector or EntityId.

    .PARAMETER From
        Defines the start of the requested timeframe.
        Supported formats:
          - UTC milliseconds
          - ISO 8601 (e.g. 2021-01-25T05:57:01.123+01:00)
          - Relative (e.g. now-24h, now-1y/w)
        Default: now-24h

    .PARAMETER To
        Defines the end of the requested timeframe.
        Supported formats:
          - UTC milliseconds
          - ISO 8601 (e.g. 2021-01-25T05:57:01.123+01:00)
          - Relative (e.g. now-6h, now-1d/d)
        Default: Current timestamp

    .EXAMPLE
        Get-DynatraceTag -EntitySelector 'type("HOST"),healthState("HEALTHY")'

        Get tags for all healthy hosts using a raw entity selector

    .EXAMPLE
        Get-DynatraceTag -EntityType HOST

        Get all tags for HOST entities

    .EXAMPLE
        Get-DynatraceTag -EntityId 'HOST-0000000000000002'

        Get tags for a specific entity by ID

    .EXAMPLE
        Get-DynatraceTag -EntityType HOST -EntityName 'web-server-01'

        Get tags for a host by display name

    .EXAMPLE
        Get-DynatraceHost | Get-DynatraceTag

        Pipe hosts from Get-DynatraceHost to get their tags

    .EXAMPLE
        Get-DynatraceTag -EntityType HOST -From 'now-7d' -To 'now-1d'

        Get tags for hosts within a specific timeframe

    .NOTES
        https://docs.dynatrace.com/docs/dynatrace-api/environment-api/custom-tags/get-tags
#>

    [CmdletBinding(DefaultParameterSetName = 'BySelector')]
    param(
        [Parameter(Mandatory, ParameterSetName = 'BySelector')]
        [ValidateLength(1, 2000)]
        [string]$EntitySelector,

        [Parameter(Mandatory, ParameterSetName = 'ByType')]
        [Parameter(ParameterSetName = 'ByName')]
        [Parameter(ParameterSetName = 'ById')]
        [ValidateSet('HOST', 'HOST_GROUP')]
        [string]$EntityType = 'HOST',

        [Parameter(Mandatory, ParameterSetName = 'ById', ValueFromPipelineByPropertyName)]
        [Alias('id', 'HostId', 'ScopeId')]
        [string]$EntityId,

        [Parameter(Mandatory, ParameterSetName = 'ByName')]
        [Alias('displayname', 'HostName')]
        [string]$EntityName,

        [string]$From,

        [string]$To
    )

    begin {
        Write-Verbose "[$($MyInvocation.MyCommand.Name)] Function started"
        Write-Debug "[$($MyInvocation.MyCommand.Name)] Function started"

        $EnvironmentID = (Get-DynatracePSConfig).EnvironmentID

        $uri = "https://$EnvironmentID.live.dynatrace.com/api/v2/tags"
    }

    process {
        # Build the entity selector based on the parameter set used
        switch ($PSCmdlet.ParameterSetName) {
            'BySelector' {
                $selector = $EntitySelector
            }
            'ByType' {
                $selector = "type(`"$EntityType`")"
            }
            'ById' {
                $selector = "entityId(`"$EntityId`")"
                Write-Verbose "[$($MyInvocation.MyCommand.Name)] Querying tags for entity: $EntityId"
            }
            'ByName' {
                $selector = "type(`"$EntityType`"),entityName.equals(`"$EntityName`")"
                Write-Verbose "[$($MyInvocation.MyCommand.Name)] Querying tags for entity name: $EntityName (type: $EntityType)"
            }
        }

        $GetParameter = @{
            entitySelector = $selector
        }
        if ($From) {
            $GetParameter += @{from = $From }
        }
        if ($To) {
            $GetParameter += @{to = $To }
        }

        Write-Verbose "[$($MyInvocation.MyCommand.Name)] $Uri | Selector: $selector"

        $splatParameters = @{
            Uri          = $uri
            GetParameter = $GetParameter
        }
        Invoke-DynatraceAPIMethod @splatParameters
    }
    end {
        Write-Verbose "[$($MyInvocation.MyCommand.Name)] Complete"
        Write-Debug "[$($MyInvocation.MyCommand.Name)] Complete"
    }
}

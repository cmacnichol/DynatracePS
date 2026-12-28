function Remove-DynatraceTag {
    <#
    .SYNOPSIS
        Remove tags from entities in Dynatrace environment using the v2 API

    .DESCRIPTION
        Remove tags from entities in Dynatrace environment using the v2 API.
        Supports multiple ways to specify which entities to remove tags from:
          - EntitySelector: Raw entity selector string for full control
          - EntityType: Target by entity type (e.g. HOST, HOST_GROUP)
          - EntityId: Target by entity ID (accepts pipeline input)
          - EntityName: Target by entity display name
        Only one of these may be used at a time.

        By default, removes tags matching both key and value exactly.
        Use -DeleteAllWithKey to remove all tags with the given key regardless of value.

    .PARAMETER EntitySelector
        The entity selector string that specifies which entities to remove tags from.
        Max length: 2000 characters. Cannot be combined with EntityType, EntityId, or EntityName.

    .PARAMETER EntityType
        The entity type to remove tags from. Defaults to HOST.
        Valid values: HOST, HOST_GROUP.
        Cannot be combined with EntitySelector.

    .PARAMETER EntityId
        The Dynatrace entity ID to remove tags from.
        Accepts pipeline input by property name.
        Cannot be combined with EntitySelector, EntityType, or EntityName.

    .PARAMETER EntityName
        The entity display name to remove tags from. Uses EntityType for type context.
        Cannot be combined with EntitySelector or EntityId.

    .PARAMETER Key
        The key of the tag to delete. Required.
        For value-only tags, specify the value here.
        Accepts pipeline input by property name.

    .PARAMETER Value
        The value of the tag to delete. Ignored if -DeleteAllWithKey is specified.
        For value-only tags, specify the value in the -Key parameter instead.
        Accepts pipeline input by property name.

    .PARAMETER DeleteAllWithKey
        If specified, all tags with the given key are deleted regardless of value.
        When not specified, only tags with an exact match of key and value are deleted.

    .EXAMPLE
        Remove-DynatraceTag -EntityId 'HOST-0000000000000002' -Key 'mainApp'

        Remove the key-only tag 'mainApp' from a specific host

    .EXAMPLE
        Remove-DynatraceTag -EntityId 'HOST-0000000000000002' -Key 'bookings' -Value '42'

        Remove the tag 'bookings:42' from a specific host

    .EXAMPLE
        Remove-DynatraceTag -EntityId 'HOST-0000000000000002' -Key 'environment' -DeleteAllWithKey

        Remove all tags with key 'environment' from a host regardless of value

    .EXAMPLE
        Remove-DynatraceTag -EntityType HOST -Key 'decommission' -DeleteAllWithKey

        Remove all 'decommission' tags from every host

    .EXAMPLE
        Get-DynatraceHost -DisplayName 'web-server-01' | Remove-DynatraceTag -Key 'temporary'

        Pipe a host from Get-DynatraceHost and remove a tag

    .EXAMPLE
        $csv | Remove-DynatraceTag

        Remove tags from a CSV with 'id', 'Key', and optionally 'Value' columns

    .NOTES
        https://docs.dynatrace.com/docs/dynatrace-api/environment-api/custom-tags/delete-tags
#>

    [CmdletBinding(SupportsShouldProcess, DefaultParameterSetName = 'BySelector')]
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
        [Alias('id')]
        [string]$EntityId,

        [Parameter(Mandatory, ParameterSetName = 'ByName')]
        [string]$EntityName,

        [Parameter(Mandatory, ValueFromPipelineByPropertyName)]
        [ValidateNotNullOrEmpty()]
        [string]$Key,

        [Parameter(ValueFromPipelineByPropertyName)]
        [string]$Value,

        [switch]$DeleteAllWithKey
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
                Write-Verbose "[$($MyInvocation.MyCommand.Name)] Removing tags from entity: $EntityId"
            }
            'ByName' {
                $selector = "type(`"$EntityType`"),entityName.equals(`"$EntityName`")"
                Write-Verbose "[$($MyInvocation.MyCommand.Name)] Removing tags from entity name: $EntityName (type: $EntityType)"
            }
        }

        $GetParameter = @{
            entitySelector = $selector
            key            = $Key
        }
        if ($Value -and -not $DeleteAllWithKey) {
            $GetParameter['value'] = $Value
        }
        if ($DeleteAllWithKey) {
            $GetParameter['deleteAllWithKey'] = 'true'
        }

        # Build description for ShouldProcess
        if ($DeleteAllWithKey) {
            $tagSummary = "$Key (all values)"
        }
        elseif ($Value) {
            $tagSummary = "${Key}:${Value}"
        }
        else {
            $tagSummary = $Key
        }

        Write-Verbose "[$($MyInvocation.MyCommand.Name)] $Uri | Selector: $selector | Removing: $tagSummary"

        $splatParameters = @{
            Uri          = $uri
            Method       = 'DELETE'
            GetParameter = $GetParameter
        }

        if ($PSCmdlet.ShouldProcess("$selector", "Remove tag: $tagSummary")) {
            Invoke-DynatraceAPIMethod @splatParameters
        }
    }
    end {
        Write-Verbose "[$($MyInvocation.MyCommand.Name)] Complete"
        Write-Debug "[$($MyInvocation.MyCommand.Name)] Complete"
    }
}

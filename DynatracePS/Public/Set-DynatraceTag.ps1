function Set-DynatraceTag {
    <#
    .SYNOPSIS
        Add tags to entities in Dynatrace environment using the v2 API

    .DESCRIPTION
        Add tags to entities in Dynatrace environment using the v2 API.
        Supports multiple ways to specify which entities to tag:
          - EntitySelector: Raw entity selector string for full control
          - EntityType: Target by entity type (e.g. HOST, HOST_GROUP)
          - EntityId: Target by entity ID (accepts pipeline input)
          - EntityName: Target by entity display name
        Only one of these may be used at a time.

        Tags can be specified in two ways (mutually exclusive):
          - Tag: A hashtable for setting one or more tags at once
          - Key/Value: Individual parameters, useful for pipeline input by property name

    .PARAMETER EntitySelector
        The entity selector string that specifies which entities to tag.
        Max length: 2000 characters. Cannot be combined with EntityType, EntityId, or EntityName.

    .PARAMETER EntityType
        The entity type to apply tags to. Defaults to HOST.
        Valid values: HOST, HOST_GROUP.
        Cannot be combined with EntitySelector.

    .PARAMETER EntityId
        The Dynatrace entity ID to apply tags to.
        Accepts pipeline input by property name.
        Cannot be combined with EntitySelector, EntityType, or EntityName.

    .PARAMETER EntityName
        The entity display name to apply tags to. Uses EntityType for type context.
        Cannot be combined with EntitySelector or EntityId.

    .PARAMETER Tag
        A hashtable of tags to apply. Keys are tag names, values are tag values.
        Use $null or empty string for key-only tags. Cannot be combined with Key/Value.

        Example: @{ mainApp = $null; bookings = '42' }

    .PARAMETER Key
        The tag key name. Use this with -Value for individual tag input or pipeline
        binding by property name. Cannot be combined with -Tag.

    .PARAMETER Value
        The tag value. Optional — omit for a key-only tag.
        Can only be used with -Key.

    .EXAMPLE
        Set-DynatraceTag -EntityType HOST -Tag @{ environment = 'production' }

        Add the 'environment:production' tag to all hosts

    .EXAMPLE
        Set-DynatraceTag -EntityId 'HOST-0000000000000002' -Tag @{ mainApp = $null; bookings = '42' }

        Add multiple tags to a specific host using a hashtable

    .EXAMPLE
        Set-DynatraceTag -EntityId 'HOST-0000000000000002' -Key 'mainApp'

        Add a key-only tag to a specific host

    .EXAMPLE
        Set-DynatraceTag -EntityId 'HOST-0000000000000002' -Key 'bookings' -Value '42'

        Add a key:value tag to a specific host

    .EXAMPLE
        Get-DynatraceHost -DisplayName 'web-server-01' | Set-DynatraceTag -Tag @{ role = 'webserver' }

        Pipe a host from Get-DynatraceHost and apply a tag

    .EXAMPLE
        $csv | Set-DynatraceTag

        Apply tags from a CSV with 'id', 'Key', and optionally 'Value' columns

    .EXAMPLE
        Set-DynatraceTag -EntitySelector 'type("HOST"),mzName("Production")' -Tag @{ managed = 'true' }

        Add a tag to all hosts in the Production management zone using a raw selector

    .NOTES
        https://docs.dynatrace.com/docs/dynatrace-api/environment-api/custom-tags/post-tags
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

        [ValidateNotNullOrEmpty()]
        [hashtable]$Tag,

        [Parameter(ValueFromPipelineByPropertyName)]
        [ValidateNotNullOrEmpty()]
        [string]$Key,

        [Parameter(ValueFromPipelineByPropertyName)]
        [string]$Value
    )

    begin {
        Write-Verbose "[$($MyInvocation.MyCommand.Name)] Function started"
        Write-Debug "[$($MyInvocation.MyCommand.Name)] Function started"

        # Validate that Tag and Key are not both specified
        if ($Tag -and $Key) {
            throw "Parameters 'Tag' and 'Key' cannot be used together. Use either -Tag hashtable or -Key/-Value parameters."
        }

        $EnvironmentID = (Get-DynatracePSConfig).EnvironmentID

        $uri = "https://$EnvironmentID.live.dynatrace.com/api/v2/tags"
        $Headers = @{ 'Content-Type' = 'application/json; charset=utf-8' }

        # If Tag hashtable is provided, build the body once in begin
        if ($Tag) {
            $tagsArray = @()
            foreach ($tagKey in $Tag.Keys) {
                $tagObject = @{ key = $tagKey }
                if ($Tag[$tagKey]) {
                    $tagObject['value'] = $Tag[$tagKey]
                }
                $tagsArray += $tagObject
            }
            $Body = @{ tags = $tagsArray } | ConvertTo-Json -Depth 5
            Write-Debug "[$($MyInvocation.MyCommand.Name)] Request body: $Body"
        }
    }

    process {
        # If Key is provided (per-item pipeline input), build the body per item
        if ($Key) {
            $tagObject = @{ key = $Key }
            if ($Value) {
                $tagObject['value'] = $Value
            }
            $tagsArray = @($tagObject)
            $Body = @{ tags = $tagsArray } | ConvertTo-Json -Depth 5
            Write-Debug "[$($MyInvocation.MyCommand.Name)] Request body: $Body"
        }
        elseif (-not $Tag) {
            throw "You must specify either -Tag or -Key to define the tags to apply."
        }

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
                Write-Verbose "[$($MyInvocation.MyCommand.Name)] Setting tags for entity: $EntityId"
            }
            'ByName' {
                $selector = "type(`"$EntityType`"),entityName.equals(`"$EntityName`")"
                Write-Verbose "[$($MyInvocation.MyCommand.Name)] Setting tags for entity name: $EntityName (type: $EntityType)"
            }
        }

        $GetParameter = @{
            entitySelector = $selector
        }

        $tagSummary = ($tagsArray | ForEach-Object {
                if ($_.value) { "$($_.key):$($_.value)" } else { $_.key }
            }) -join ', '

        Write-Verbose "[$($MyInvocation.MyCommand.Name)] $Uri | Selector: $selector | Tags: $tagSummary"

        $splatParameters = @{
            Uri          = $uri
            Method       = 'POST'
            Body         = $Body
            Headers      = $Headers
            GetParameter = $GetParameter
        }

        if ($PSCmdlet.ShouldProcess("$selector", "Add tags: $tagSummary")) {
            Invoke-DynatraceAPIMethod @splatParameters
        }
    }
    end {
        Write-Verbose "[$($MyInvocation.MyCommand.Name)] Complete"
        Write-Debug "[$($MyInvocation.MyCommand.Name)] Complete"
    }
}

function Set-DynatraceSettingsObject {
    <#
    .SYNOPSIS
        Create or update a settings object in Dynatrace environment

    .DESCRIPTION
        Create or update a settings object in Dynatrace environment using the
        Settings API v2 POST endpoint. This is a service function intended to be
        called by higher-level functions that target specific schemas (e.g.
        New-DynatraceOwnershipTeam).

        Can also be called directly when you need full control over the settings
        payload.

    .PARAMETER SchemaId
        The schema on which the object is based (e.g. builtin:ownership.teams).
        Use Get-DynatraceSettingsSchema to discover available schemas.

    .PARAMETER Scope
        The scope that the object targets. Common values include 'environment'
        for environment-level settings, or an entity ID for entity-scoped settings.
        Defaults to 'environment'.

    .PARAMETER Value
        A hashtable representing the settings value. The structure depends on the
        target schema. Use Get-DynatraceSettingsSchema -SchemaID <id> to discover
        the expected structure.

    .PARAMETER SchemaVersion
        Optional. The version of the schema to use. If omitted, the latest version
        is used by the API.

    .PARAMETER ValidateOnly
        If specified, the request only validates the submitted object without saving it.

    .PARAMETER OutputAsJson
        Output the API response as a JSON string.

    .EXAMPLE
        $value = @{
            name        = 'Platform Engineering'
            description = 'Platform Engineering Team'
            identifier  = 'platform-engineering'
            contactDetails = @(
                @{ integrationType = 'EMAIL'; email = 'platform@example.com' }
            )
            responsibilities = @{
                development   = $true
                infrastructure = $true
                security      = $false
            }
        }
        Set-DynatraceSettingsObject -SchemaId 'builtin:ownership.teams' -Value $value

        Create an ownership team settings object

    .EXAMPLE
        Set-DynatraceSettingsObject -SchemaId 'builtin:ownership.teams' -Value $value -ValidateOnly

        Validate the settings object without saving

    .EXAMPLE
        Set-DynatraceSettingsObject -SchemaId 'builtin:management-zones' -Value $mzValue -OutputAsJson

        Create a settings object and return the response as JSON

    .NOTES
        https://docs.dynatrace.com/docs/dynatrace-api/environment-api/settings/objects/post-object
        API token requires settings.write scope
#>

    [CmdletBinding(SupportsShouldProcess)]
    param(
        [Parameter(Mandatory)]
        [ArgumentCompleter({
                param($commandName, $parameterName, $wordToComplete, $commandAst, $fakeBoundParameters)
                (Get-DynatraceSettingsSchema).schemaId |
                Where-Object { $_ -like "$wordToComplete*" } |
                ForEach-Object { $_ }
            })]
        [string]$SchemaId,

        [string]$Scope = 'environment',

        [Parameter(Mandatory)]
        [hashtable]$Value,

        [string]$SchemaVersion,

        [switch]$ValidateOnly,

        [switch]$OutputAsJson
    )

    begin {
        Write-Verbose "[$($MyInvocation.MyCommand.Name)] Function started"
        Write-Debug "[$($MyInvocation.MyCommand.Name)] Function started"

        $EnvironmentID = (Get-DynatracePSConfig).EnvironmentID

        $uri = "https://$EnvironmentID.live.dynatrace.com/api/v2/settings/objects"

        Write-Verbose "[$($MyInvocation.MyCommand.Name)] $Uri"
    }

    process {
        $settingsObject = @{
            schemaId = $SchemaId
            scope    = $Scope
            value    = $Value
        }

        if ($SchemaVersion) {
            $settingsObject['schemaVersion'] = $SchemaVersion
        }

        # The API expects an array of settings objects
        $Body = @($settingsObject) | ConvertTo-Json -Depth 20

        Write-Debug "[$($MyInvocation.MyCommand.Name)] Request body: $Body"

        $GetParameter = @{}
        if ($ValidateOnly) {
            $GetParameter['validateOnly'] = 'true'
        }

        $splatParameters = @{
            Uri         = $uri
            Method      = 'POST'
            Body        = $Body
            ContentType = 'application/json; charset=utf-8'
        }

        if ($GetParameter.Count -gt 0) {
            $splatParameters['GetParameter'] = $GetParameter
        }

        $action = if ($ValidateOnly) { 'Validate' } else { 'Create' }

        if ($PSCmdlet.ShouldProcess("$SchemaId (scope: $Scope)", "$action settings object")) {
            try {
                $output = Invoke-DynatraceAPIMethod @splatParameters
            }
            catch {
                $_
                return
            }

            if ($OutputAsJson) {
                $output | ConvertTo-Json -Depth 10
            }
            else {
                $output
            }
        }
    }
    end {
        Write-Verbose "[$($MyInvocation.MyCommand.Name)] Complete"
        Write-Debug "[$($MyInvocation.MyCommand.Name)] Complete"
    }
}

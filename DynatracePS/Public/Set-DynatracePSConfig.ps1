function Set-DynatracePSConfig {
    <#
.SYNOPSIS
    Set the Dynatrace SaaS Environment ID to use when connecting

.DESCRIPTION
    Set the Dynatrace SaaS Environment ID to use when connecting
    Saves the information to DynatracePS/config.json file in user profile.
    Supports Prod and PreProd environments with separate credential storage.

.PARAMETER EnvironmentID
    Dynatrace SaaS Environment ID. This is the left most part of the hostname name:  envid.live.dynatrace.com

.PARAMETER AccountUuid
    Dynatrace Account ID. You can find the UUID on the Account > Account management API page, during creation of an OAuth client

.PARAMETER OAuthClientSecret
    The client_secret value that is created in the Account management API page. Used for connecting to Dynatrace Account Management API

.PARAMETER AccessToken
    The access token or personal access token for Dynatrace API

.PARAMETER BearerToken
    The bearer token for Dynatrace Platform APIs (e.g. DQL query endpoint).
    Requires storage:query scope for DQL queries.

.PARAMETER Environment
    The environment tag to store credentials under. Valid values are 'Prod' and 'PreProd'.
    Defaults to 'Prod'. Each environment stores its own set of credentials.

.EXAMPLE
    Set-DynatracePSConfig -EnvironmentID 'envid' -AccountUuid 'dynatrace-account-id'

    Set config for the default Prod environment

.EXAMPLE
    Set-DynatracePSConfig -EnvironmentID 'preprod-envid' -AccessToken 'dt0c01.XXX' -Environment PreProd

    Set config for the PreProd environment

.EXAMPLE
    Set-DynatracePSConfig -BearerToken 'dt0c01.XXXXXXXX.XXXXXXXX'

.NOTES
    https://www.dynatrace.com/support/help/dynatrace-api/basics/dynatrace-api-authentication#tabgroup--generate-token--personal-access-token
    https://www.dynatrace.com/support/help/get-started/access-tokens
#>
    [CmdletBinding()]
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseShouldProcessForStateChangingFunctions', '',
        Justification = 'This function is trivial enough that we do not need ShouldProcess')]
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSAvoidUsingConvertToSecureStringWithPlainText', '',
        Justification = 'There is no other easy way to do this. at least i can not come up with it at 1am')]
    Param (
        [String]$EnvironmentID,
        [String]$AccountUuid,
        [String]$OAuthClientSecret,
        [String]$AccessToken,
        [String]$BearerToken,
        [ValidateSet('Prod', 'PreProd')]
        [String]$Environment = 'Prod'
    )
    begin {
        Write-Verbose "[$($MyInvocation.MyCommand.Name)] Function started"

        $basePath = "$([Environment]::GetFolderPath('ApplicationData'))\DynatracePS"

        # Prod uses the base filenames for backward compatibility
        # PreProd uses prefixed filenames
        if ($Environment -eq 'Prod') {
            $prefix = ''
        }
        else {
            $prefix = "${Environment}_"
        }

        $cliXmlFile = "$basePath\${prefix}OauthSecret.xml"
        Write-Verbose "[$($MyInvocation.MyCommand.Name)] [$Environment] Oauth secret will be stored in $cliXmlFile"

        $AccessXmlFile = "$basePath\${prefix}AccessToken.xml"
        Write-Verbose "[$($MyInvocation.MyCommand.Name)] [$Environment] Access token will be stored in $AccessXmlFile"

        $BearerXmlFile = "$basePath\${prefix}BearerToken.xml"
        Write-Verbose "[$($MyInvocation.MyCommand.Name)] [$Environment] Bearer token will be stored in $BearerXmlFile"

        $configPath = "$basePath\${prefix}config.json"
        Write-Verbose "[$($MyInvocation.MyCommand.Name)] [$Environment] Configuration will be stored in $configPath"

        if (-not (Test-Path $configPath)) {
            # If the config file doesn't exist, create it
            $null = New-Item -Path $configPath -ItemType File -Force
        }
    }

    process {
        $ExistingConfig = Get-DynatracePSConfig -Environment $Environment

        # If no environment ID passed in, and there is existing value, use existing
        if ((-not $EnvironmentID) -and ($ExistingConfig.EnvironmentID)) {
            $EnvironmentID = $ExistingConfig.EnvironmentID
        }
        if ((-not $AccountUuid) -and ($ExistingConfig.AccountUuid)) {
            $AccountUuid = $ExistingConfig.AccountUuid
        }
        $config = [ordered]@{
            EnvironmentID = $EnvironmentID
            AccountUuid   = $AccountUuid
        }
        $config | ConvertTo-Json | Set-Content -Path "$configPath"

        if ($OAuthClientSecret) {
            $username = 'DynatraceAccountManagement'
            $pass = ConvertTo-SecureString $OAuthClientSecret -AsPlainText -Force
            [PSCredential]$credential = New-Object System.Management.Automation.PSCredential(
                $UserName, $pass
            )
            $credential | Export-Clixml $cliXmlFile
        }

        if ($AccessToken) {
            $username = 'DynatraceAccess'
            $pass = ConvertTo-SecureString $AccessToken -AsPlainText -Force
            [PSCredential]$credential = New-Object System.Management.Automation.PSCredential(
                $UserName, $pass
            )
            $credential | Export-Clixml $AccessXmlFile
        }

        if ($BearerToken) {
            $username = 'DynatraceBearer'
            $pass = ConvertTo-SecureString $BearerToken -AsPlainText -Force
            [PSCredential]$credential = New-Object System.Management.Automation.PSCredential(
                $UserName, $pass
            )
            $credential | Export-Clixml $BearerXmlFile
        }
    }

    end {
        Write-Verbose "[$($MyInvocation.MyCommand.Name)] Complete"
    }
} # end function

function Get-DynatracePSConfig {
    <#
.SYNOPSIS
    Get default configurations for DynatracePS from config.json file

.DESCRIPTION
    Get default configurations for DynatracePS from config.json file.
    Supports Prod and PreProd environments with separate credential storage.

.PARAMETER Environment
    The environment tag to retrieve credentials for. Valid values are 'Prod' and 'PreProd'.
    Defaults to 'Prod'.

.EXAMPLE
    Get-DynatracePSConfig

    Get the default Prod configuration

.EXAMPLE
    Get-DynatracePSConfig -Environment PreProd

    Get the PreProd configuration
#>
    [CmdletBinding()]
    [OutputType([PSCustomObject])]
    Param (
        [ValidateSet('Prod', 'PreProd')]
        [String]$Environment = (Get-DynatraceActiveEnvironment)
    )

    begin {
        Write-Verbose "[$($MyInvocation.MyCommand.Name)] Function started"
        Write-Debug "[$($MyInvocation.MyCommand.Name)] Function started"

        $basePath = "$([Environment]::GetFolderPath('ApplicationData'))\DynatracePS"

        # Prod uses the base filenames for backward compatibility
        # PreProd uses prefixed filenames
        if ($Environment -eq 'Prod') {
            $prefix = ''
        }
        else {
            $prefix = "${Environment}_"
        }

        $config = "$basePath\${prefix}config.json"
        $OauthXmlFile = "$basePath\${prefix}OauthSecret.xml"
        $AccessXmlFile = "$basePath\${prefix}AccessToken.xml"
        $BearerXmlFile = "$basePath\${prefix}BearerToken.xml"
    }

    process {
        $Output = [PSCustomObject]@()
        if (Test-Path $config) {
            Write-Verbose "[$($MyInvocation.MyCommand.Name)] Getting config from [$config]"
            if (Test-Path $OauthXmlFile) {
                Write-Verbose "[$($MyInvocation.MyCommand.Name)] Getting Oauth Secret from [$OauthXmlFile]"
                $OauthCredential = [PSCredential](Import-Clixml $OauthXmlFile)
                $OauthClientSecret = $OauthCredential.GetNetworkCredential().Password
            }
            else {
                $OauthClientSecret = ''
            }
            if (Test-Path $AccessXmlFile) {
                Write-Verbose "[$($MyInvocation.MyCommand.Name)] Getting Access Token from [$AccessXmlFile]"
                $AccessCredential = [PSCredential](Import-Clixml $AccessXmlFile)
                $AccessToken = $AccessCredential.GetNetworkCredential().Password
            }
            else {
                $AccessToken = ''
            }
            if (Test-Path $BearerXmlFile) {
                Write-Verbose "[$($MyInvocation.MyCommand.Name)] Getting Bearer Token from [$BearerXmlFile]"
                $BearerCredential = [PSCredential](Import-Clixml $BearerXmlFile)
                $BearerToken = $BearerCredential.GetNetworkCredential().Password
            }
            else {
                $BearerToken = ''
            }
            $Output = (Get-Content -Path "$config" -ErrorAction Stop | ConvertFrom-Json)
            $Output | Add-Member -MemberType NoteProperty -Name OauthClientSecret -Value $OauthClientSecret
            $Output | Add-Member -MemberType NoteProperty -Name AccessToken -Value $AccessToken
            $Output | Add-Member -MemberType NoteProperty -Name BearerToken -Value $BearerToken
            $Output | Add-Member -MemberType NoteProperty -Name Environment -Value $Environment
        }
        else {
            Write-Warning "[$($MyInvocation.MyCommand.Name)] No config found at [$config]"
            Write-Warning "[$($MyInvocation.MyCommand.Name)] Use Set-DynatracePSConfig -Environment $Environment first!"
            return
        }
        $Output
    }
    end {
        Write-Verbose "[$($MyInvocation.MyCommand.Name)] Function complete"
    }
} # end function


function Set-DynatraceHostGroupName {
    <#
    .SYNOPSIS
        Sets the host group name for one or more Dynatrace hosts via the OneAgent Remote Configuration Management API

    .DESCRIPTION
        Sets the host group name for one or more Dynatrace hosts using the
        OneAgent Remote Configuration Management endpoint. Accepts pipeline
        input by property name, making it easy to pipe output from Get-DynatraceHost
        or a CSV import.

    .PARAMETER EntityId
        The entity ID of the host (e.g. HOST-XXXXXXXXXXXX).

    .PARAMETER HostGroupName
        The name of the host group to assign to the host.

    .EXAMPLE
        Set-DynatraceHostGroupName -EntityId 'HOST-0000000000000002' -HostGroupName 'Production_SQL'

        Set the host group for a single host

    .EXAMPLE
        Get-DynatraceHost -DisplayName 'SQL' -Match | Set-DynatraceHostGroupName -HostGroupName 'SQL_Servers'

        Set the host group for all hosts matching 'SQL'

    .EXAMPLE
        $csv | Set-DynatraceHostGroupName

        Set the host group for hosts from a CSV with 'id' and 'HostGroupName' columns

    .NOTES
        https://docs.dynatrace.com/docs/dynatrace-api/environment-api/deployment/oneagent/remote-configuration-management
    #>

    [CmdletBinding(SupportsShouldProcess)]
    param(
        [Parameter(Mandatory, ValueFromPipelineByPropertyName, ValueFromPipeline)]
        [Alias('Scope', 'HostId', 'ScopeId', 'id')]
        [ValidateNotNullOrEmpty()]
        [string[]]$EntityId,

        [Parameter(Mandatory, ValueFromPipelineByPropertyName)]
        [ValidateNotNullOrEmpty()]
        [string]$HostGroupName
    )

    begin {
        Write-Verbose "[$($MyInvocation.MyCommand.Name)] Function started"
        $EnvironmentID = (Get-DynatracePSConfig).EnvironmentID
        $uri = "https://$EnvironmentID.live.dynatrace.com/api/v2/oneagents/remoteConfigurationManagement"
        $Headers = @{ 'Content-Type' = 'application/json; charset=utf-8' }
        $entityList = @()
        $hostCount = 0
    }

    process {
        foreach ($id in $EntityId) {
            $hostCount++
            Write-Progress -Activity 'Set-DynatraceHostGroupName' -Status "Collecting hosts: $hostCount processed" -CurrentOperation $id
            Write-Verbose "[$($MyInvocation.MyCommand.Name)] Adding EntityId: $id"
            $entityList += "$id"
        }
    }

    end {
        if ($entityList.Count -gt 0) {
            Write-Progress -Activity 'Set-DynatraceHostGroupName' -Status "Submitting $($entityList.Count) host(s) to Dynatrace API" -CurrentOperation 'Sending request...'

            $Body = @{
                entities   = @($entityList)
                operations = @(
                    @{
                        attribute = 'hostGroup'
                        operation = 'set'
                        value     = $HostGroupName
                    }
                )
            } | ConvertTo-Json -Depth 10

            Write-Debug "[$($MyInvocation.MyCommand.Name)] Request body: $Body"

            $splatParameters = @{
                Uri     = $uri
                Method  = 'POST'
                Body    = $Body
                Headers = $Headers
            }

            if ($PSCmdlet.ShouldProcess("Set host group name to '$HostGroupName' for $($entityList.Count) host(s)")) {
                $response = Invoke-DynatraceAPIMethod @splatParameters
                Write-Progress -Activity 'Set-DynatraceHostGroupName' -Completed

                if ($response) {
                    Write-Debug "[$($MyInvocation.MyCommand.Name)] Response: $($response | Out-String)"
                }
                Write-Output "Successfully submitted host group name change to '$HostGroupName' for $($entityList.Count) host(s)."
            }
            else {
                Write-Progress -Activity 'Set-DynatraceHostGroupName' -Completed
            }
        }
        Write-Verbose "[$($MyInvocation.MyCommand.Name)] Complete"
    }
}

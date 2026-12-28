function Set-DynatraceHostMonitoringMode {
    <#
    .SYNOPSIS
        Sets Dynatrace host monitoring mode via Settings API v2 for one or more host scopes
    #>
    [CmdletBinding(SupportsShouldProcess)]
    param(
        [Parameter(Mandatory, ValueFromPipelineByPropertyName, ValueFromPipeline)]
        [Alias('EntityId', 'HostId', 'ScopeId', 'id')]
        [ValidateNotNullOrEmpty()]
        [string[]]$Scope,

        [Parameter(Mandatory, ValueFromPipelineByPropertyName)]
        [ValidateSet('INFRA_ONLY', 'DISCOVERY', 'FULL_STACK')]
        [string]$MonitoringMode,

        [Parameter(ValueFromPipelineByPropertyName)]
        [ValidateNotNullOrEmpty()]
        [string]$SchemaVersion = '1.3'
    )

    begin {
        Write-Verbose "[$($MyInvocation.MyCommand.Name)] Function started"
        $EnvironmentID = (Get-DynatracePSConfig).EnvironmentID
        $uri = "https://$EnvironmentID.live.dynatrace.com/api/v2/settings/objects"
        $Headers = @{ 'Content-Type' = 'application/json; charset=utf-8' }
        $payloadObjects = @()
        $hostCount = 0
    }

    process {
        # PowerShell pipeline binding resolves aliases (e.g. 'id' -> $Scope)
        # automatically, so we always use the parameter variables directly.
        Write-Verbose "[$($MyInvocation.MyCommand.Name)] Processing MonitoringMode: $MonitoringMode for Scope(s): $($Scope -join ', ')"
        
        foreach ($s in $Scope) {
            $hostCount++
            Write-Progress -Activity 'Set-DynatraceHostMonitoringMode' -Status "Collecting hosts: $hostCount processed" -CurrentOperation $s
            Write-Debug "[$($MyInvocation.MyCommand.Name)] Adding payload for Scope: $s with MonitoringMode: $MonitoringMode"
            
            $payloadObjects += @{
                schemaId      = 'builtin:host.monitoring.mode'
                schemaVersion = $SchemaVersion
                scope         = $s
                value         = @{
                    monitoringMode = $MonitoringMode
                }
            }
        }
    }

    end {
        if ($payloadObjects.Count -gt 0) {
            Write-Progress -Activity 'Set-DynatraceHostMonitoringMode' -Status "Submitting $($payloadObjects.Count) host(s) to Dynatrace API" -CurrentOperation 'Sending request...'

            $Body = $payloadObjects | ConvertTo-Json -Depth 10 -AsArray
            $splatParameters = @{
                Uri     = $uri
                Method  = 'POST'
                Body    = $Body
                Headers = $Headers
            }

            if ($PSCmdlet.ShouldProcess("Set monitoring mode for $($payloadObjects.Count) host(s)")) {
                Invoke-DynatraceAPIMethod @splatParameters
                Write-Progress -Activity 'Set-DynatraceHostMonitoringMode' -Completed
                Write-Output -InputObject "Successfully set monitoring mode for $($payloadObjects.Count) host(s)."
            }
            else {
                Write-Progress -Activity 'Set-DynatraceHostMonitoringMode' -Completed
            }
        }
        Write-Verbose "[$($MyInvocation.MyCommand.Name)] Complete"
    }
}

function Invoke-DynatraceAPIMethod {
    <#
.SYNOPSIS
    Invoke a method in the Dynatrace API. This is a service function to be called by other functions.

.DESCRIPTION
    Invoke a method in the Dynatrace API. This is a service function to be called by other functions.

.PARAMETER Uri
    Uri to use for Invoke-RestMethod

.PARAMETER Method
    Defaults to GET

.PARAMETER AuthorizationType
    Type of authorization header to use. 'ApiToken' (default) uses 'Api-Token' prefix,
    'Bearer' uses 'Bearer' prefix. The DQL query endpoint requires Bearer auth.

.PARAMETER Headers
    Headers to use. Will be joined with authorization header.

.PARAMETER GetParameter
    Get parameters to include

.PARAMETER RestResponseProperty
    Property of the rest response to return as results.

.PARAMETER LevelOfRecursion
    Internal parameter used to help determine how far into the matrix we are

.EXAMPLE
    Invoke-DynatraceAPIMethod -Uri https://environmentid.live.dynatrace.com/api/v2/entityTypes -RestResponseProperty types

.NOTES
    https://api.dynatrace.com/spec/#/
    
#>

    [CmdletBinding()]
    [OutputType([PSObject])]
    param(
        [Parameter(Mandatory)]
        [Uri]$Uri,
        [Microsoft.PowerShell.Commands.WebRequestMethod]$Method = 'GET',
        [Hashtable]$Headers,
        [Hashtable]$GetParameter = @{},
        [string]$RestResponseProperty,
        [System.Object]$Body,
        [string]$ContentType,
        [ValidateSet('ApiToken', 'Bearer')]
        [string]$AuthorizationType = 'ApiToken',
        [int]$LevelOfRecursion = 1
    )

    begin {
        Write-Verbose "[$($MyInvocation.MyCommand.Name) $LevelOfRecursion] Function started"
        Write-Debug "[$($MyInvocation.MyCommand.Name) $LevelOfRecursion] Function started. PSBoundParameters: $($PSBoundParameters | Out-String)"

        #region Headers
        $config = Get-DynatracePSConfig

        if ($AuthorizationType -eq 'Bearer') {
            $token = $config.BearerToken
            if (-not $token) {
                $PSCmdlet.ThrowTerminatingError(
                    [System.Management.Automation.ErrorRecord]::new(
                        [System.InvalidOperationException]::new(
                            "Must first configure a bearer token with Set-DynatracePSConfig -BearerToken <token>."
                        ),
                        'DynatracePS.MissingBearerToken',
                        [System.Management.Automation.ErrorCategory]::AuthenticationError,
                        $null
                    )
                )
            }
            $_headers = @{
                Authorization = "Bearer $token"
            }
        }
        else {
            $token = $config.AccessToken
            if (-not $token) {
                $PSCmdlet.ThrowTerminatingError(
                    [System.Management.Automation.ErrorRecord]::new(
                        [System.InvalidOperationException]::new(
                            "Must first configure an access token with Set-DynatracePSConfig -AccessToken <token>."
                        ),
                        'DynatracePS.MissingAccessToken',
                        [System.Management.Automation.ErrorCategory]::AuthenticationError,
                        $null
                    )
                )
            }
            $_headers = @{
                Authorization = "Api-Token $token"
            }
        }
        if ($Headers) {
            $_headers += $Headers
        }
        #endregion Headers

        # Create a hash table from the query in the URI, makes it easier to 
        # manage in powershell
        #
        $uriQuery = ConvertTo-ParameterHash -Uri $Uri

        # Generate the Get parameter hashtable that we will use
        #
        $internalGetParameter = Join-Hashtable $uriQuery, $GetParameter
        [Uri]$LeftPartOfURI = $Uri.GetLeftPart('Path')

        # Concat the url and query together to form the URI address we are going to use
        #
        [Uri]$FinalURI = "{0}{1}" -f $LeftPartOfURI, (ConvertTo-GetParameter $internalGetParameter)

        Write-Verbose "[$($MyInvocation.MyCommand.Name) $LevelOfRecursion] FinalURI: [$FinalUri]"
    }

    process {
        try {
            $splatParameters = @{
                Uri     = $FinalURI
                Method  = $Method
                Headers = $_headers
            }
            # If -body parm is used, we add it to the splat parameters
            #
            if ($body) {
                Write-Debug "[$($MyInvocation.MyCommand.Name) $LevelOfRecursion] body: $($body | Out-String)"
                $splatParameters += @{
                    Body = $body
                }
            }
            # if contenttype is defined, add it to the parameters
            #
            if ($ContentType) {
                $splatParameters += @{
                    ContentType = $ContentType
                }
            }

            Write-Debug "[$($MyInvocation.MyCommand.Name) $LevelOfRecursion] splatParameters: $($splatParameters | Out-String)"

            # Invoke-WebRequest (IWR) to Dynatrace. We use IWR instead of Invoke-RestMethod (IRM) because of reasons:
            # 1) IWR is standard from PS version 3 and up. IRM is not
            # 2) IRM doesn't do good job of returning headers and status codes consistently. IWR does.
            #
            # https://www.truesec.com/hub/blog/invoke-webrequest-or-invoke-restmethod
            #
            $Response = Invoke-WebRequest @splatParameters
            $RestResponse = $Response.Content | ConvertFrom-JSON
            $ResponseHeaders = $Response.Headers
            $StatusCode = $Response.StatusCode

            Write-Debug "[$($MyInvocation.MyCommand.Name) $LevelOfRecursion] RestResponse: $($RestResponse | Out-String)"
            Write-Debug "[$($MyInvocation.MyCommand.Name) $LevelOfRecursion] ResponseHeaders: $($ResponseHeaders | Out-String)"
            Write-Debug "[$($MyInvocation.MyCommand.Name) $LevelOfRecursion] StatusCode: $($StatusCode | Out-String)"

        }
        catch {
            Write-Verbose "[$($MyInvocation.MyCommand.Name) $LevelOfRecursion] HTTP error from $uri"

            # Try to extract the response body from the error — Dynatrace APIs
            # often return useful JSON details even on error status codes
            $errorBody = $null
            $StatusCode = 0
            try {
                if ($_.ErrorDetails.Message) {
                    # PowerShell 7+ stores the response body in ErrorDetails
                    $errorBody = $_.ErrorDetails.Message | ConvertFrom-Json
                }
                elseif ($_.Exception.Response) {
                    # PowerShell 5.x — read from the response stream
                    $stream = $_.Exception.Response.GetResponseStream()
                    $reader = New-Object System.IO.StreamReader($stream)
                    $reader.BaseStream.Position = 0
                    $errorBody = $reader.ReadToEnd() | ConvertFrom-Json
                    $reader.Close()
                }
                if ($_.Exception.Response) {
                    $StatusCode = [int]$_.Exception.Response.StatusCode
                }
            }
            catch {
                Write-Debug "[$($MyInvocation.MyCommand.Name) $LevelOfRecursion] Could not parse error response body"
            }

            if ($errorBody) {
                $detailMessage = if ($errorBody.error.message) { $errorBody.error.message } else { $errorBody | Out-String }
                Write-Error "[$($MyInvocation.MyCommand.Name)] HTTP $StatusCode from ${uri}: $detailMessage"
            }
            else {
                Write-Error "[$($MyInvocation.MyCommand.Name)] $($_.Exception.Message)"
            }
            return
        }

        Write-Verbose "[$($MyInvocation.MyCommand.Name) $LevelOfRecursion] Executed RestMethod"

        if ($StatusCode -in (201, 204)) {
            Write-Verbose "[$($MyInvocation.MyCommand.Name) $LevelOfRecursion] Response code $($StatusCode): Success"
        }

        if ($RestResponse) {
            if ($RestResponseProperty) {
                $result = ($RestResponse).$RestResponseProperty
            }
            else {
                $result = $RestResponse
            }

            # Pagination only applies to GET requests. POST/PUT/DELETE
            # responses should never trigger recursive page fetching.
            #
            if ($Method -eq 'GET') {
                Write-Verbose "[$($MyInvocation.MyCommand.Name) $LevelOfRecursion] nextPageKey: $($RestResponse.nextPageKey)"

                # Set next page key to get
                #
                $NextPageKey = $RestResponse.nextPageKey

                if ($NextPageKey) {
                    # Output results from this page, then recurse for the next
                    #
                    $result

                    if (-not $PSBoundParameters["GetParameter"]) {
                        $PSBoundParameters["GetParameter"] = $internalGetParameter
                    }

                    $PSBoundParameters["GetParameter"]['nextPageKey'] = $NextPageKey
                    $PSBoundParameters["LevelOfRecursion"] = $LevelOfRecursion + 1

                    Write-Verbose "[$($MyInvocation.MyCommand.Name) $LevelOfRecursion] Calling Invoke-DynatraceApiMethod"

                    # Call this same function again (recursion)
                    #
                    $result = Invoke-DynatraceApiMethod @PSBoundParameters
                }
            }

            $result
        }
    }
    end {
        Write-Verbose "[$($MyInvocation.MyCommand.Name)] Complete"
        Write-Debug "[$($MyInvocation.MyCommand.Name)] Complete"
    }
}
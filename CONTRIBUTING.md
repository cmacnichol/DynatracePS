# DynatracePS Module Standards

Standards and conventions for contributing functions to the DynatracePS PowerShell module.

---

## Module Architecture

```
DynatracePS/
├── DynatracePS.psd1          # Module manifest — lists all exported functions
├── DynatracePS.psm1          # Module loader — dot-sources Public/ and Private/
├── Public/                   # Exported functions (one function per file)
└── Private/                  # Internal helper functions (not exported)
```

- **One function per file**. Filename must match the function name (e.g. `Set-DynatraceTag.ps1` → `function Set-DynatraceTag`).
- **Public functions** are dot-sourced by the `.psm1` and must be listed in the `FunctionsToExport` array in `DynatracePS.psd1`.
- **Private functions** are dot-sourced but not exported. The core API wrapper is `Invoke-DynatraceAPIMethod`.

---

## Naming Conventions

- **Verb-DynatraceNoun** format (e.g. `Get-DynatraceTag`, `Set-DynatraceHostGroupName`)
- Verbs must be from `Get-Verb` (approved verbs)
- Pascal case, singular nouns

---

## Comment-Based Help (Required)

Every public function must include a full comment-based help block inside the function body, before `[CmdletBinding()]`:

```powershell
function Verb-DynatraceNoun {
    <#
    .SYNOPSIS
        Brief one-line description

    .DESCRIPTION
        Detailed description. Document supported parameter combinations and
        mutual exclusivity here.

    .PARAMETER ParamName
        Description of each parameter. Include accepted formats, defaults,
        and constraints.

    .EXAMPLE
        Verb-DynatraceNoun -ParamName 'value'

        Description of what the example does

    .NOTES
        https://docs.dynatrace.com/docs/dynatrace-api/...
    #>
```

### Help requirements:
- `.SYNOPSIS` — one line
- `.DESCRIPTION` — explain all parameter combinations, entity selection modes, etc.
- `.PARAMETER` — one entry per parameter
- `.EXAMPLE` — at least 3 examples covering common use cases (direct call, pipeline, hashtable)
- `.NOTES` — link to the relevant Dynatrace API docs page

---

## Function Structure

All functions use `begin`/`process`/`end` blocks:

```powershell
function Verb-DynatraceNoun {
    <# ... help ... #>

    [CmdletBinding()] # or [CmdletBinding(SupportsShouldProcess)]
    param( ... )

    begin {
        Write-Verbose "[$($MyInvocation.MyCommand.Name)] Function started"
        Write-Debug "[$($MyInvocation.MyCommand.Name)] Function started"

        # One-time setup: config, URI, headers, pre-built request body
        $EnvironmentID = (Get-DynatracePSConfig).EnvironmentID
        $uri = "https://$EnvironmentID.live.dynatrace.com/api/v2/..."
    }

    process {
        # Per-pipeline-item work
    }

    end {
        Write-Verbose "[$($MyInvocation.MyCommand.Name)] Complete"
        Write-Debug "[$($MyInvocation.MyCommand.Name)] Complete"
    }
}
```

### Key rules:
- Environment config (`Get-DynatracePSConfig`) goes in `begin`
- URI construction goes in `begin`
- Static request bodies (e.g. `-Tag` hashtable) are built in `begin`
- Per-item bodies (e.g. `-Key`/`-Value` pipeline input) are built in `process`

---

## Verbose/Debug Logging

Use consistent `[$FunctionName]` prefix format throughout:

```powershell
Write-Verbose "[$($MyInvocation.MyCommand.Name)] Descriptive message: $variable"
Write-Debug "[$($MyInvocation.MyCommand.Name)] Request body: $Body"
```

- `Write-Verbose` for operational info (selectors, entity IDs, API URIs)
- `Write-Debug` for detailed data (request bodies, full responses)
- Both `Write-Verbose` and `Write-Debug` in `begin` and `end` for "Function started" / "Complete"

---

## API Calls

All API calls go through `Invoke-DynatraceAPIMethod` (private function) using splatting:

```powershell
$splatParameters = @{
    Uri          = $uri
    Method       = 'POST'           # Omit for GET (default)
    Body         = $Body            # JSON string, include for POST/PUT
    Headers      = $Headers         # Include for POST/PUT: @{ 'Content-Type' = 'application/json; charset=utf-8' }
    GetParameter = $GetParameter    # Query string parameters as hashtable
}
Invoke-DynatraceAPIMethod @splatParameters
```

### Method-specific patterns:

| Method | Body | Headers | GetParameter |
|--------|------|---------|--------------|
| `GET` | — | — | Entity selector, filters, timeframe |
| `POST` | JSON (`ConvertTo-Json -Depth 5+`) | `Content-Type: application/json; charset=utf-8` | Entity selector |
| `DELETE` | — | — | Entity selector, key, value |

### DQL queries

For DQL-based functions (e.g. `Get-DynatraceHost`), use `Invoke-DynatraceQuery` instead:

```powershell
$splatParameters = @{
    Query = $dqlQuery
}
$response = Invoke-DynatraceQuery @splatParameters
```

---

## Parameter Design

### Validation attributes
- `[ValidateNotNullOrEmpty()]` on all required string/hashtable parameters
- `[ValidateLength(1, 2000)]` on entity selector strings
- `[ValidateSet(...)]` for enumerated values (entity types, etc.)

### Pipeline support
- `[ValueFromPipelineByPropertyName]` for entity IDs (with `[Alias('id')]`)
- `[ValueFromPipelineByPropertyName]` for Key/Value parameters (CSV pipeline scenarios)
- `[ValueFromPipeline]` when the whole object is accepted

### Entity selection parameter sets
When a function targets entities, use these four parameter sets consistently:

```powershell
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
    [Alias('id')]
    [string]$EntityId,

    [Parameter(Mandatory, ParameterSetName = 'ByName')]
    [string]$EntityName
)
```

The selector switch in `process`:

```powershell
switch ($PSCmdlet.ParameterSetName) {
    'BySelector' { $selector = $EntitySelector }
    'ByType'     { $selector = "type(`"$EntityType`")" }
    'ById'       { $selector = "entityId(`"$EntityId`")" }
    'ByName'     { $selector = "type(`"$EntityType`"),entityName.equals(`"$EntityName`")" }
}
```

---

## ShouldProcess (Destructive Operations)

Functions that modify state (`Set-`, `Remove-`, `New-`, `Update-`) must declare `SupportsShouldProcess` and wrap the API call:

```powershell
[CmdletBinding(SupportsShouldProcess)]

# In process block:
if ($PSCmdlet.ShouldProcess("$target", "Action description")) {
    Invoke-DynatraceAPIMethod @splatParameters
}
```

- First argument = target resource (entity selector, ID, etc.)
- Second argument = human-readable action (e.g. "Add tags: environment:production")
- `Get-` functions do **not** use ShouldProcess

---

## JSON Serialization

Always specify depth:

```powershell
$Body = @{ tags = $tagsArray } | ConvertTo-Json -Depth 5
```

Minimum depth of 5 for simple payloads, 10 for deeply nested structures.

---

## Manifest Updates

When adding a new public function, add its name to the `FunctionsToExport` array in `DynatracePS.psd1`:

```powershell
FunctionsToExport = @(
    ...
    'New-FunctionName',
    ...
)
```

---

## API References

The Dynatrace OpenAPI specs are not stored in this repository. Each tenant serves them, and they are the place to look up endpoints, parameters, request and response schemas, and error codes:

- Environment API v1 and v2, and the Configuration API: `https://<environment-id>.live.dynatrace.com/rest-api-doc/`
- Grail DQL Query API (used by `Invoke-DynatraceQuery`): see the [DQL query documentation](https://docs.dynatrace.com/docs/dynatrace-api/environment-api/grail/query)

---

## Checklist for New Functions

- [ ] One function per `.ps1` file in `Public/` (filename matches function name)
- [ ] Full comment-based help (`.SYNOPSIS`, `.DESCRIPTION`, `.PARAMETER`, `.EXAMPLE`, `.NOTES`)
- [ ] `[CmdletBinding()]` with `SupportsShouldProcess` for mutating operations
- [ ] `begin`/`process`/`end` block structure
- [ ] Verbose/Debug logging with `[$($MyInvocation.MyCommand.Name)]` prefix
- [ ] Config and URI setup in `begin`
- [ ] API calls via `Invoke-DynatraceAPIMethod` using splatting
- [ ] Entity selection parameter sets (BySelector/ByType/ById/ByName) when targeting entities
- [ ] `[ValidateNotNullOrEmpty()]` on mandatory string and hashtable parameters
- [ ] Pipeline support (`ValueFromPipelineByPropertyName`) where applicable
- [ ] `ConvertTo-Json -Depth 5+` (never omit `-Depth`)
- [ ] Function name added to `FunctionsToExport` in `DynatracePS.psd1`

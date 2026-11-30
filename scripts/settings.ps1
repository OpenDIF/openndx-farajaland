# Reads settings from ndx/.env, the file Docker Compose reads for the NDX stack.
# Dot-sourced by init.ps1 and members/run-member-services.ps1, so a value changed
# in ndx/.env reaches the containers and these scripts alike. PowerShell
# counterpart of scripts/settings.sh.
#
# Usage: . scripts/settings.ps1; $value = Get-Setting NAME default
#
# Get-Setting returns NAME from the environment if it is set there, otherwise
# from ndx/.env, otherwise the given default. As in Docker Compose, a value in
# single or double quotes keeps everything between its quotes, and an unquoted
# value ends at " #" (an inline comment).

$NdxEnvFile = Join-Path (Split-Path -Parent $PSScriptRoot) 'ndx/.env'

function Get-Setting {
    param(
        [Parameter(Mandatory)][string]$Name,
        [string]$Default = ''
    )

    $value = ''
    $fromEnvironment = [Environment]::GetEnvironmentVariable($Name)

    if ($null -ne $fromEnvironment) {
        $value = $fromEnvironment
    }
    elseif (Test-Path -LiteralPath $NdxEnvFile -PathType Leaf) {
        # The last NAME= line wins, as in Compose.
        $line = [IO.File]::ReadAllText($NdxEnvFile).Replace("`r", '').Split("`n") |
            Where-Object { $_.StartsWith("$Name=") } |
            Select-Object -Last 1

        if ($null -ne $line) {
            $value = $line.Substring($Name.Length + 1)
            if ($value -match "^'([^']*)'") {
                $value = $Matches[1]
            }
            elseif ($value -match '^"([^"]*)"') {
                $value = $Matches[1]
            }
            else {
                $value = $value -replace '\s+#.*$', ''
                $value = $value -replace '\s+$', ''
            }
        }
    }

    if ([string]::IsNullOrEmpty($value)) { return $Default }
    return $value
}

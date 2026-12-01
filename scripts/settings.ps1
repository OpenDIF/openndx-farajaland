# Reads settings from ndx/.env, the file Docker Compose reads for the NDX stack.
# Dot-sourced by init.ps1 and members/run-member-services.ps1, so a value changed
# in ndx/.env reaches the containers and these scripts alike. PowerShell
# counterpart of scripts/settings.sh.
#
# Usage: . scripts/settings.ps1; $value = Get-Setting NAME default
#
# Get-Setting returns NAME from the environment if it is set there, otherwise
# from ndx/.env, otherwise the given default. As in Docker Compose, a value in
# single or double quotes keeps everything between its quotes (double quotes
# also decode backslash escapes such as \" and \\), and an unquoted value ends
# at " #" (an inline comment).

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
        # The last assignment of NAME wins, as in Compose. Whitespace may surround
        # the = (`NAME = value` is valid), but the name must match exactly (case
        # included), so NAME does not pick up NAME_OTHER. Whitespace after the =
        # stays in the captured text, so it can still separate an inline comment
        # from an empty value (`NAME= # comment`).
        $assignment = '^\s*' + [regex]::Escape($Name) + '\s*=(.*)$'
        $line = [IO.File]::ReadAllText($NdxEnvFile).Replace("`r", '').Split("`n") |
            Where-Object { $_ -cmatch $assignment } |
            Select-Object -Last 1

        if ($null -ne $line) {
            $value = [regex]::Match($line, $assignment, 'None').Groups[1].Value
            if ($value -match "^\s*'([^']*)'") {
                $value = $Matches[1]
            }
            elseif ($value -match '^\s*"((?:[^"\\]|\\.)*)"') {
                # Inside double quotes Compose decodes backslash escapes: \n and
                # \r are line breaks, and any other \x is the character x (so \"
                # is a quote and \\ a backslash). Single quotes decode nothing.
                $value = [regex]::Replace($Matches[1], '\\(.)', {
                    param($m)
                    switch ($m.Groups[1].Value) {
                        'n' { "`n" }
                        'r' { "`r" }
                        default { $m.Groups[1].Value }
                    }
                })
            }
            else {
                $value = $value -replace '\s+#.*$', ''
                $value = $value.Trim()
            }
        }
    }

    if ([string]::IsNullOrEmpty($value)) { return $Default }
    return $value
}

# Disable Python VirtualEnv native prompt so Oh My Posh takes control
$env:VIRTUAL_ENV_DISABLE_PROMPT = 1

# Oh My Posh first
if ($env:POSH_THEMES_PATH) {
    $themesDir = $env:POSH_THEMES_PATH
}
else {
    $themesDir = "$env:LOCALAPPDATA\Programs\oh-my-posh\themes"
}

oh-my-posh init pwsh --config "$themesDir\WF.omp.json" | Invoke-Expression

# Lazy load: Terminal-Icons and PSFzf are loaded once, right after the first prompt
# appears (the shell is usable immediately instead of waiting for them).
# Until then Tab / Ctrl+R / Ctrl+T behave as default; after that, they use fzf.
$null = Register-EngineEvent -SourceIdentifier PowerShell.OnIdle -MaxTriggerCount 1 -Action {
    Import-Module Terminal-Icons -Global -ErrorAction SilentlyContinue
    Import-Module PSFzf -Global
    Set-PSReadLineKeyHandler -Key Tab -ScriptBlock { Invoke-FzfTabCompletion }
    Set-PsFzfOption -TabExpansion -PSReadlineChordProvider 'Ctrl+t' -PSReadlineChordReverseHistory 'Ctrl+r'
}

# History
Set-Alias -Name history -Value Get-FullHistory -Option AllScope -Force
function Get-FullHistory { bat (Get-PSReadLineOption).HistorySavePath }

Set-Alias -Name histcode -Value Open-FullHistory -Option AllScope -Force
function Open-FullHistory { code (Get-PSReadLineOption).HistorySavePath }

# winget
Set-Alias -Name wupgrade -Value Upgrade-WingetPackages -Option AllScope -Force
function Upgrade-WingetPackages { winget upgrade --all --include-unknown --silent --accept-package-agreements --accept-source-agreements --force }

Set-Alias -Name wupdate -Value Update-WingetPackages -Option AllScope -Force
function Update-WingetPackages { winget update }

# Firewall Rules
function Get-FwInfo {
    param([string[]]$Name)
    foreach ($n in $Name) {
        Get-NetFirewallRule -DisplayName $n | ForEach-Object {
            $p = $_ | Get-NetFirewallPortFilter
            $a = $_ | Get-NetFirewallAddressFilter
            [PSCustomObject]@{
                DisplayName   = $_.DisplayName
                Enabled       = $_.Enabled
                Direction     = $_.Direction
                Protocol      = $p.Protocol
                LocalPort     = $p.LocalPort
                RemotePort    = $p.RemotePort
                LocalAddress  = $a.LocalAddress
                RemoteAddress = $a.RemoteAddress
            }
        }
    }
}

# IP NETWORK INFO
function Get-NetInfo {
    # Get only the adapters that are connected (Status = Up)
    $adapters = Get-NetAdapter | Where-Object { $_.Status -eq "Up" }

    foreach ($adapter in $adapters) {
        $index = $adapter.ifIndex

        # ---------- IPv4 + Subnet Mask ----------
        $ipv4Info = Get-NetIPAddress -InterfaceIndex $index -AddressFamily IPv4 -ErrorAction SilentlyContinue | Select-Object -First 1

        if ($ipv4Info) {
            $prefix = $ipv4Info.PrefixLength

            # Build the subnet mask from the prefix (24 -> 255.255.255.0)
            $binary = ("1" * $prefix).PadRight(32, "0")
            $octet1 = [Convert]::ToInt32($binary.Substring(0, 8), 2)
            $octet2 = [Convert]::ToInt32($binary.Substring(8, 8), 2)
            $octet3 = [Convert]::ToInt32($binary.Substring(16, 8), 2)
            $octet4 = [Convert]::ToInt32($binary.Substring(24, 8), 2)
            $subnetMask = "$octet1.$octet2.$octet3.$octet4"

            $ipv4Text = "$($ipv4Info.IPAddress)/$prefix ($subnetMask)"
        }
        else {
            $ipv4Text = "N/A"
            $subnetMask = "N/A"
        }

        # ---------- IPv6 ----------
        $ipv6Info = Get-NetIPAddress -InterfaceIndex $index -AddressFamily IPv6 -ErrorAction SilentlyContinue | Select-Object -First 1

        if ($ipv6Info) {
            $ipv6Text = $ipv6Info.IPAddress
        }
        else {
            $ipv6Text = "N/A"
        }

        # ---------- Default Gateway ----------
        $config = Get-NetIPConfiguration -InterfaceIndex $index

        if ($config.IPv4DefaultGateway) {
            $gateway = $config.IPv4DefaultGateway.NextHop
        }
        else {
            $gateway = "N/A"
        }

        # ---------- DNS ----------
        $dnsInfo = Get-DnsClientServerAddress -InterfaceIndex $index -AddressFamily IPv4

        if ($dnsInfo.ServerAddresses) {
            $dns = $dnsInfo.ServerAddresses -join ", "
        }
        else {
            $dns = "N/A"
        }

        # ---------- Show the result ----------
        Write-Host ""
        Write-Host "=== $($adapter.Name) ===" -ForegroundColor Cyan
        Write-Host "Description     : $($adapter.InterfaceDescription)"
        Write-Host "MAC Address     : $($adapter.MacAddress)"
        Write-Host "IPv4 Address    : $ipv4Text"
        Write-Host "Default Gateway : $gateway"
        Write-Host "IPv6 Address    : $ipv6Text"
        Write-Host "DNS             : $dns"
    }

    # ---------- Public IP (once, at the end) ----------
    try {
        $publicIp = Invoke-RestMethod -Uri "https://api.ipify.org" -TimeoutSec 5
    }
    catch {
        $publicIp = "Could not get it (no internet?)"
    }

    Write-Host ""
    Write-Host "=== Public IP ===" -ForegroundColor Green
    Write-Host "Public IP       : $publicIp"
    Write-Host ""
}

# Terraform
Set-Alias tf terraform
function tfp { terraform plan $args }
function tfval { terraform validate }
function tfa { terraform apply $args }
function tfd { terraform destroy $args }
function tfi { terraform init $args }
function tfw { terraform workspace $args }

# Terraform Completer
if (Get-Command terraform -ErrorAction SilentlyContinue) {
    Register-ArgumentCompleter -Native -CommandName terraform, tf -ScriptBlock {
        param($commandName, $wordToComplete, $cursorPosition)
        $env:COMP_LINE = $wordToComplete
        if ($env:COMP_LINE.Length -lt $cursorPosition) {
            $env:COMP_LINE = $env:COMP_LINE + " "
        }
        $env:COMP_POINT = $cursorPosition
        terraform -autocomplete | ForEach-Object {
            [System.Management.Automation.CompletionResult]::new($_, $_, 'ParameterValue', $_)
        }
        Remove-Item Env:\COMP_LINE
        Remove-Item Env:\COMP_POINT
    }
}

# LS (lsd) alias (installed from https://github.com/lsd-rs/lsd)
# PowerShell has a built-in alias ls -> Get-ChildItem, and aliases win over functions:
# remove it so the ls function below (lsd) is the one that runs.
Remove-Item Alias:ls -Force -ErrorAction SilentlyContinue
function l { lsd --group-dirs=first }
function ls { lsd --group-dirs=first --sort=time }
function ll { lsd -lh --group-dirs=first }
function lls { lsd -lh --group-dirs=first --sort=time }
function la { lsd -a --group-dirs=first }
function lla { lsd -lha --group-dirs=first }

# PSReadLine: zsh-autosuggestions style
# Gray suggestion from history while typing (Right arrow accepts it);
# Up/Down only walk the history entries that start with what you already typed.
Set-PSReadLineOption -PredictionSource History -PredictionViewStyle InlineView
Set-PSReadLineKeyHandler -Key UpArrow -Function HistorySearchBackward
Set-PSReadLineKeyHandler -Key DownArrow -Function HistorySearchForward

# Git 
function gst { git status }
function gss { git status --short }
function gd { git diff }
function gaa { git add @args }
function gcmsg { git commit }
function ggcheck { git checkout @args }
function ggfetch { git fetch }
function ggpush { git push }
function ggpull { git pull }
function ggbranches { git branch -a }
function gdelbranch { git branch -d @args }
function gpush { git push @args }

# AWS Completer
if (Get-Command aws -ErrorAction SilentlyContinue) {
    Register-ArgumentCompleter -Native -CommandName aws -ScriptBlock {
        param($commandName, $wordToComplete, $cursorPosition)
        $env:COMP_LINE = $wordToComplete
        if ($env:COMP_LINE.Length -lt $cursorPosition) {
            $env:COMP_LINE = $env:COMP_LINE + " "
        }
        $env:COMP_POINT = $cursorPosition
        aws_completer.exe | ForEach-Object {
            [System.Management.Automation.CompletionResult]::new($_, $_, 'ParameterValue', $_)
        }
        Remove-Item Env:\COMP_LINE
        Remove-Item Env:\COMP_POINT
    }
}

# DO NOT MODIFY -- coreutils -- 60b36fc6-2d59-49df-be51-28dd2f4c3c9a
# vvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvv
# Inlining the template into the profile shaves off ~10ms (25%).
$script:__COREUTILS__ = [System.Collections.Generic.HashSet[string]]::new(
    [string[]]@('arch', 'b2sum', 'base32', 'base64', 'basename', 'basenc', 'cat', 'cksum', 'comm', 'cp', 'csplit', 'cut', 'date', 'df', 'dirname', 'du', 'echo', 'env', 'expr', 'factor', 'false', 'find', 'fmt', 'fold', 'grep', 'head', 'hostname', 'join', 'la', 'link', 'ln', 'ls', 'md5sum', 'mkdir', 'mktemp', 'mv', 'nl', 'nproc', 'numfmt', 'od', 'paste', 'pathchk', 'pr', 'printenv', 'printf', 'ptx', 'pwd', 'readlink', 'realpath', 'rm', 'rmdir', 'seq', 'sha1sum', 'sha224sum', 'sha256sum', 'sha384sum', 'sha512sum', 'shuf', 'sleep', 'sort', 'split', 'stat', 'sum', 'tac', 'tail', 'tee', 'test', 'touch', 'tr', 'true', 'truncate', 'tsort', 'unexpand', 'uniq', 'unlink', 'uptime', 'wc', 'xargs', 'yes'),
    [System.StringComparer]::OrdinalIgnoreCase
)

$script:__COREUTILS_FAST_SKIP__ = [regex]::new(
    '\b(?:' + ($script:__COREUTILS__ -join '|') + ')\b',
    [System.Text.RegularExpressions.RegexOptions]::Compiled -bor `
        [System.Text.RegularExpressions.RegexOptions]::IgnoreCase
)

# Casting the scriptblock to Func<Ast,bool> once and reusing it avoids the
# per-FindAll scriptblock-to-delegate wrapping overhead (~1.7x faster).
$script:__COREUTILS_CMD_PREDICATE__ = [System.Func[System.Management.Automation.Language.Ast, bool]] {
    param($n) $n -is [System.Management.Automation.Language.CommandAst]
}

$script:__COREUTILS_ARG_SPECIAL__ = [char[]] @("'", '"', '`', '$')

# Wrap arguments into quotes. By being a function we can properly handle $variables.
# As per MSVCRT, any `\` before `"` must be doubled to escape them.
function global:__coreutils_q {
    param($s)
    '"' + (([string]$s) -replace '(\\*)"', '$1$1\"' -replace '(\\+)$', '$1$1') + '"'
}

# PowerShell tokenizes `*"a"*` as [BareWord] instead of the expected [DoubleQuoted, BareWord, DoubleQuoted].
# To work around that we use... regex. Group 1 = 'single', 2 = "double", 3 = `escape, 4 = bare run.
$script:__COREUTILS_ARG_RX__ = [regex]::new(
    "'((?:[^']|'')*)'|""((?:[^""``]|""""|``.)*)""|``(.)|([^'""``]+)",
    [System.Text.RegularExpressions.RegexOptions]::Compiled
)
$script:__COREUTILS_ARG_EVAL__ = [System.Text.RegularExpressions.MatchEvaluator] {
    param($m)
    if ($m.Groups[1].Success) {
        # Single-quoted: literal. PS '' -> ', then MSVCRT-quote.
        $body = $m.Groups[1].Value.Replace("''", "'")
        if ($body -match '^(.*?)(\\+)$') {
            return '"' + ($matches[1] -replace '(\\*)"', '$1$1\"') + '"' + $matches[2]
        }
        return '"' + ($body -replace '(\\*)"', '$1$1\"') + '"'
    }
    if ($m.Groups[2].Success) {
        # Double-quoted: collapse PS quote-escapes to raw " / ', let ExpandString
        # resolve `n / `t / $var, then MSVCRT-quote.
        $body = $m.Groups[2].Value.
        Replace('`"', '"').
        Replace("``'", "'").
        Replace('""', '"')
        $body = $ExecutionContext.InvokeCommand.ExpandString($body)
        if ($body -match '^(.*?)(\\+)$') {
            return '"' + ($matches[1] -replace '(\\*)"', '$1$1\"') + '"' + $matches[2]
        }
        return '"' + ($body -replace '(\\*)"', '$1$1\"') + '"'
    }
    if ($m.Groups[3].Success) {
        # Backtick-escaped char outside a string: " -> \"; everything else
        # becomes a one-char quoted region so glob metas stay literal.
        $c = $m.Groups[3].Value
        if ($c -eq '"') {
            return '\"'
        }
        return '"' + $c + '"'
    }
    # Bare run: passed through unquoted so coreutils can glob it; expand $vars.
    return $ExecutionContext.InvokeCommand.ExpandString($m.Groups[4].Value)
}

# 0: not tested, 1: coreutils not installed, 2: coreutils installed.
$script:__COREUTILS_CMD_DIR_TEST__ = 0

# PSConsoleHostReadLine override that rewrites coreutils command names to their
# .cmd equivalents after PSReadLine returns (history keeps the original).
#
# Why .cmd over .exe: PSNativeCommandArgumentPassing = 'Windows' results in a behavior
# where passing bare quotes to CreateProcess() is impossible. This prevents us from
# passing "*" as "*" to coreutils and instead will be given as a bare *.
# This causes it to treat it as a glob pattern. "*.cmd" files however are automatically
# treated as PSNativeCommandArgumentPassing = 'Legacy', which preserves quotes.
# It is the only possible workaround and the only way coreutils can work at all.
function PSConsoleHostReadLine {
    [System.Diagnostics.DebuggerHidden()]
    param()

    $lastRunStatus = $?
    Microsoft.PowerShell.Core\Set-StrictMode -Off
    $line = [Microsoft.PowerShell.PSConsoleReadLine]::ReadLine($host.Runspace, $ExecutionContext, $lastRunStatus)

    # If the line contains no coreutils name, we don't need to parse the AST at all.
    if (-not $script:__COREUTILS_FAST_SKIP__.IsMatch($line)) {
        return $line
    }

    # Roamed/synced profiles can load this snippet on machines where coreutils is not installed.
    # Test for the existence of the command directory once and remember the result.
    if ($script:__COREUTILS_CMD_DIR_TEST__ -eq 0) {
        $script:__COREUTILS_CMD_DIR_TEST__ = 1
        if (Test-Path -LiteralPath 'C:\Program Files\coreutils\cmd\' -PathType Container -ErrorAction Ignore) {
            $script:__COREUTILS_CMD_DIR_TEST__ = 2
        }
    }
    if ($script:__COREUTILS_CMD_DIR_TEST__ -ne 2) {
        return $line
    }

    $ast = [System.Management.Automation.Language.Parser]::ParseInput($line, [ref]$null, [ref]$null)
    $commands = $ast.FindAll($script:__COREUTILS_CMD_PREDICATE__, $true)

    # Process right-to-left so earlier offsets stay valid after each splice.
    # In-place reverse beats Sort-Object for the typical 1-command line.
    if ($commands.Count -gt 1) {
        $commands = [System.Collections.Generic.List[object]]::new($commands)
        $commands.Reverse()
    }

    foreach ($cmd in $commands) {
        $name = $cmd.GetCommandName()
        if (!$name) {
            continue
        }

        $baseName = $name
        if ($name.EndsWith('.exe') -or $name.EndsWith('.cmd')) {
            $baseName = $name.Substring(0, $name.Length - 4)
        }
        if (!$script:__COREUTILS__.Contains($baseName)) {
            continue
        }

        # ls/la get colour + listing flags injected; la also rewrites to ls.
        $cmdElement = $cmd.CommandElements[0]
        $start = $cmdElement.Extent.StartOffset
        $end = $cmdElement.Extent.EndOffset
        $replacement = "& 'C:\Program Files\coreutils\cmd\"

        switch ($baseName) {
            'la' { $replacement += "ls.cmd' --color=auto -AFhl" }
            'ls' { $replacement += "ls.cmd' --color=auto" }
            default { $replacement += "$baseName.cmd'" }
        }

        # Walk command elements, merging adjacent ones whose extents touch
        # (e.g. `'a'*` parses as [SingleQuoted, BareWord] but is one shell word).
        # The inverse case `*'a'*` parses as a single BareWord whose text
        # contains the embedded quotes, which is why AST-only analysis
        # isn't enough and we still need to re-tokenize the source span.
        $argsStart = $end
        $argsEnd = $cmd.Extent.EndOffset
        $rewrittenArgs = ''
        $elements = $cmd.CommandElements
        $count = $elements.Count
        $i = 1
        while ($i -lt $count) {
            $first = $elements[$i]
            $wordStart = $first.Extent.StartOffset
            $wordEnd = $first.Extent.EndOffset
            $merged = $false
            while ($i + 1 -lt $count -and $elements[$i + 1].Extent.StartOffset -eq $wordEnd) {
                $i++
                $wordEnd = $elements[$i].Extent.EndOffset
                $merged = $true
            }
            $source = $line.Substring($wordStart, $wordEnd - $wordStart)
            $rewrittenArgs += $line.Substring($argsStart, $wordStart - $argsStart)
            $argsStart = $wordEnd
            # IndexOfAny beats running the regex per arg.
            if ($source.IndexOfAny($script:__COREUTILS_ARG_SPECIAL__) -lt 0) {
                $rewrittenArgs += $source
                $i++
                continue
            }
            # A single un-merged PS expression that needs $var resolution
            # (bare $var, "...$var...", $x.Member, $($expr), etc.).
            # Defer evaluation to runtime so the value reaches coreutils as a literal arg.
            # This matches POSIX behaviour where variable expansions don't result in globbing.
            if (-not $merged -and
                ($first -is [System.Management.Automation.Language.VariableExpressionAst] -or
                $first -is [System.Management.Automation.Language.ExpandableStringExpressionAst] -or
                $first -is [System.Management.Automation.Language.MemberExpressionAst])) {
                $rewrittenArgs += '(__coreutils_q ' + $source + ')'
                $i++
                continue
            }
            # Slow path: re-tokenise and re-emit as MSVCRT-style quoting,
            # then wrap in PS single quotes so PS hands the body verbatim.
            $windowsQuoted = $script:__COREUTILS_ARG_RX__.Replace($source, $script:__COREUTILS_ARG_EVAL__)
            $rewrittenArgs += "'" + $windowsQuoted.Replace("'", "''") + "'"
            $i++
        }
        $rewrittenArgs += $line.Substring($argsStart, $argsEnd - $argsStart)

        $line = $line.Substring(0, $start) + $replacement + $rewrittenArgs + $line.Substring($argsEnd)
    }

    return $line
}
# ^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^
# DO NOT MODIFY -- coreutils -- 60b36fc6-2d59-49df-be51-28dd2f4c3c9a

# Let the lsd functions (ls, la) win: stop the coreutils hook from rewriting them.
# Kept outside the coreutils block so a coreutils update doesn't remove it.
foreach ($name in 'ls', 'la') { [void]$script:__COREUTILS__.Remove($name) }

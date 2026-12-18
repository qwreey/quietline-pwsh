# quietline-pwsh - a PowerShell port of quietline-fish.
#
#   -> err! 1 (Command not found) 12s taken      result line, only when there is something to say
#   ________________________________________     top line, one color per prompt
#   | user @ host : ~/Des/project [main +1 !2]   content line
#   |$                                           prompt line
#
# Laid out as quietline-fish is:
#
#   conf.default.ps1   the colors and the prompts on the line, in order
#   libprompt.ps1      the list of prompts and the blocks they are called by
#   librender.ps1      the buffer the prompts put their text into
#   prompts\           one file for each prompt, read when it is first added
#   git-info.ps1       what the prompts that look at a repository share
#
# This file is what PowerShell itself needs: the prompt function, the state
# of the command that just ran, and the repaint while the line editor idles.
#
# Every file is kept ASCII-only on purpose: Windows PowerShell 5.1 reads a
# BOM-less script in the system code page, so every glyph is built from its
# code point instead of being typed in.

$script:Here = $PSScriptRoot

# What every prompt shares. conf.default.ps1 fills in the colors.
$script:Config = @{
	ColorSymbol  = ''                                      # a prompt that is given no content color
	ColorTopline = ''                                      # a prompt that is given no top line color
	ResultPrefix = ''                                      # what the result line starts with
	GlyphTop     = [string][char]0x2581                    # lower one eighth block
	PromptPath   = @(Join-Path $PSScriptRoot 'prompts')    # folders prompts are looked for in
}

. (Join-Path $PSScriptRoot 'librender.ps1')
. (Join-Path $PSScriptRoot 'libprompt.ps1')

$script:Repainting    = $false
$script:LastHistoryId = -1
$script:LastErrorSeen = $null
$script:Last          = @{ Ok = $true; Code = $null; Error = $null; Duration = [TimeSpan]::Zero }
$script:Location      = @{ Path = $null; IsFileSystem = $false }
$script:LinesGiven    = -1   # line count PSReadLine was last given, -1 before the first
$script:SignGiven     = ''   # prompt sign PSReadLine was last given

# Records in Last how the command that just ran ended, for the prompts of
# the result line.
# An empty Enter runs nothing and the first prompt follows nothing: both
# read as a success that took no time.
function Update-QtmLast([bool]$Ok, $Code) {
	$script:Last = @{ Ok = $true; Code = $null; Error = $null; Duration = [TimeSpan]::Zero }

	# Tell a PowerShell error from a failed program
	$newest = $null
	if ($global:Error.Count -gt 0) { $newest = $global:Error[0] }
	$failedInShell = -not [object]::ReferenceEquals($newest, $script:LastErrorSeen)
	$script:LastErrorSeen = $newest

	# Nothing to record when nothing ran or at the first prompt
	$entry = Get-History -Count 1
	if (-not $entry -or $entry.Id -eq $script:LastHistoryId) { return }
	$first = $script:LastHistoryId -eq -1
	$script:LastHistoryId = $entry.Id
	if ($first) { return }

	$script:Last.Duration = $entry.EndExecutionTime - $entry.StartExecutionTime
	if ($Ok) { return }

	# A PowerShell error has no exit code; $LASTEXITCODE would be an older command's.
	$script:Last.Ok = $false
	if ($failedInShell) { $script:Last.Error = $newest }
	elseif ($null -ne $Code -and $Code -ne 0) { $script:Last.Code = $Code }
}

# Records in Location where the shell is. True when that is not where it was.
function Update-QtmLocation {
	$current = $ExecutionContext.SessionState.Path.CurrentLocation
	$isFileSystem = $current.Provider.Name -eq 'FileSystem'
	$path = $current.Path
	if ($isFileSystem) { $path = $current.ProviderPath }

	# A table of its own for every prompt: what is worked out for it does not outlive it.
	$moved = $path -ne $script:Location.Path
	$script:Location = @{ Path = $path; IsFileSystem = $isFileSystem }

	return $moved
}

# Gives PSReadLine what it needs to repaint the prompt in place: the count
# of lines above the input line, and the sign in its two colors.
function Sync-QtmReadLine {
	if (-not $script:HasReadLine) { return }

	if ($script:RenderLines -ne $script:LinesGiven) {
		try {
			Set-PSReadLineOption -ExtraPromptLineCount $script:RenderLines
			$script:LinesGiven = $script:RenderLines
		} catch { }
	}

	if ($script:RenderSign) {
		$sign = $script:RenderSign -join "`n"
		if ($sign -ne $script:SignGiven) {
			try {
				Set-PSReadLineOption -PromptText $script:RenderSign
				$script:SignGiven = $sign
			} catch { }
		}
	}
}

# The whole prompt as text: result line, top line, content line, prompt line.
function Get-QtmPromptText([bool]$Ok, $Code) {
	# A new prompt, not a repaint: take in the command and the location
	if (-not $script:Repainting) {
		Update-QtmLast $Ok $Code
		if (Update-QtmLocation) { Invoke-QtmHook 'OnPwd' }
		Invoke-QtmHook 'OnPrompt'
	}

	# Collapsible prompts are the first to go when the line does not fit
	$columns = 0
	try { $columns = $Host.UI.RawUI.WindowSize.Width } catch { }
	Invoke-QtmRender $false
	if ($columns -gt 0 -and $script:RenderWidth -ge $columns) { Invoke-QtmRender $true }

	$text = Get-QtmRender
	Sync-QtmReadLine

	return $text
}

# With PSConsoleHostReadLine on the call stack the prompt was asked for by
# something inside the line editor (a key handler calling InvokePrompt), not by
# the shell after a command: the same prompt again, result line and all.

# The prompt itself. $? has to be read before anything else runs.
$script:PromptBlock = {
	$ok = $?
	$code = $global:LASTEXITCODE

	try {
		# Asked for from inside the line editor: a repaint
		if (-not $script:Repainting) {
			foreach ($frame in Get-PSCallStack) {
				if ($frame.Command -eq 'PSConsoleHostReadLine') { $script:Repainting = $true; break }
			}
		}

		Get-QtmPromptText $ok $code
	} catch {
		"quietline: $($_.Exception.Message)`nPS> "
	} finally {
		$script:Repainting = $false
		$global:LASTEXITCODE = $code
	}
}

# Runs while PSReadLine waits for a key.
# A prompt that has something new to show since it was drawn - an answer
# that came late - says so from OnIdle, and the prompt is drawn again.
$script:IdleBlock = {
	$repaint = $false
	foreach ($entry in $script:Prompts) {
		$block = $entry.Definition.OnIdle
		if ($block -and (& $block $entry.Options)) { $repaint = $true }
	}
	if (-not $repaint) { return }

	$script:Repainting = $true
	try { [Microsoft.PowerShell.PSConsoleReadLine]::InvokePrompt() } catch { $script:Repainting = $false }
}

function Get-QuietlineConfig {
	<# .SYNOPSIS The table of what every prompt shares: default colors, the result prefix, where prompts are looked for. #>
	return $script:Config
}

function Enable-Quietline {
	<# .SYNOPSIS Makes quietline the prompt of this session, laid out by a config file. #>
	param([string]$Config = (Join-Path $PSScriptRoot 'conf.default.ps1'))

	Clear-QuietlinePrompt
	# Dot-sourced inside a block: run with &, the file would be the script scope
	# of all it calls; without the block, its variables would be ours.
	& { . $args[0] } $Config

	$script:HasReadLine = [bool](Get-Module PSReadLine)
	Set-Item -Path function:global:prompt -Value $script:PromptBlock

	# Only our own subscription is replaced: other modules may idle too.
	if ($script:IdleJob) {
		Get-EventSubscriber | Where-Object { $_.Action -eq $script:IdleJob } | Unregister-Event -ErrorAction SilentlyContinue
	}

	# An event action runs in a scope of its own, so it comes back in through the module.
	$name = $ExecutionContext.SessionState.Module.Name
	$action = [scriptblock]::Create("`$module = Get-Module '$name'; if (`$module) { & `$module { & `$script:IdleBlock } }")
	$script:IdleJob = Register-EngineEvent -SourceIdentifier PowerShell.OnIdle -Action $action
}

Export-ModuleMember -Function Enable-Quietline, Get-QuietlineConfig, Get-QuietlineColor,
	Add-QuietlinePrompt, Get-QuietlinePrompt, Remove-QuietlinePrompt, Clear-QuietlinePrompt

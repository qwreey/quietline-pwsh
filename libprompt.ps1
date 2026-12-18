# libprompt - the prompts in use, and what each of them asks to be called for.
#
# A prompt is one file in prompts\, or in any folder of PromptPath. The file
# is read the first time the prompt is added and gives back a table:
#
#   Defaults   a block that gives the options with their default values
#   Render     draws: puts text with Add-QtmContent, Add-QtmResult, Add-QtmPrompt
#   OnPrompt   runs once for every new prompt, not for a repaint
#   OnPwd      runs when the location has changed
#   OnIdle     runs while the line editor waits for a key; true asks for a repaint
#
# Every block is called with the options of the prompt it was added as, so
# one file can be on the line twice with different options.

$script:Prompts     = New-Object System.Collections.ArrayList
$script:Definitions = @{}
$script:Libraries   = @{}

# Reads a file of this folder that more than one prompt needs, once.
function Import-QtmLibrary([string]$Name) {
	if ($script:Libraries[$Name]) { return }
	$script:Libraries[$Name] = $true
	. (Join-Path $script:Here "$Name.ps1")
}

# The table a prompt file gives back, read from the file the first time.
function Import-QtmPrompt([string]$Type) {
	$definition = $script:Definitions[$Type]
	if ($definition) { return $definition }

	foreach ($folder in $script:Config.PromptPath) {
		$file = Join-Path $folder "$Type.ps1"
		if ([IO.File]::Exists($file)) {
			$definition = . $file
			break
		}
	}
	if ($definition -isnot [hashtable]) {
		throw "quietline: no prompt '$Type' in $($script:Config.PromptPath -join ', ')"
	}

	$script:Definitions[$Type] = $definition
	return $definition
}

# As names the prompt for Get- and Remove-QuietlinePrompt when the name of
# its file will not do. Collapsible prompts are left out when the line is
# wider than the window.
function Add-QuietlinePrompt([string]$Type, [hashtable]$Options = @{}, [string]$As, [switch]$Collapsible) {
	<# .SYNOPSIS Adds a prompt at the end of the line: Add-QuietlinePrompt git @{ Staged = 'S' }. #>
	$definition = Import-QtmPrompt $Type

	# The defaults, with the given options laid over them
	$merged = @{}
	if ($definition.Defaults) { $merged = & $definition.Defaults }
	foreach ($key in $Options.Keys) {
		if (-not $merged.ContainsKey($key)) {
			throw "quietline: prompt '$Type' has no option '$key'. It has: $(($merged.Keys | Sort-Object) -join ', ')"
		}
		$merged[$key] = $Options[$key]
	}

	if (-not $As) { $As = $Type }
	[void]$script:Prompts.Add(@{
		Name        = $As
		Type        = $Type
		Options     = $merged
		Collapsible = [bool]$Collapsible
		Definition  = $definition
	})
}

function Get-QuietlinePrompt([string]$Name) {
	<# .SYNOPSIS The prompts on the line, or the ones of a name. Options can be changed in place. #>
	foreach ($entry in $script:Prompts) {
		if (-not $Name -or $entry.Name -eq $Name) { $entry }
	}
}

function Remove-QuietlinePrompt([string[]]$Name) {
	<# .SYNOPSIS Takes the prompts of these names off the line. #>
	foreach ($entry in @($script:Prompts)) {
		if ($Name -contains $entry.Name) { $script:Prompts.Remove($entry) }
	}
}

function Clear-QuietlinePrompt {
	<# .SYNOPSIS Takes every prompt off the line, to build it anew with Add-QuietlinePrompt. #>
	$script:Prompts.Clear()
}

# Runs one kind of block - OnPrompt, OnPwd - of every prompt that has it.
function Invoke-QtmHook([string]$Hook) {
	foreach ($entry in $script:Prompts) {
		$block = $entry.Definition[$Hook]
		if ($block) { & $block $entry.Options }
	}
}

# Runs Render of every prompt into an emptied buffer.
# Collapsed leaves out the prompts that were added as collapsible.
function Invoke-QtmRender([bool]$Collapsed) {
	Clear-QtmRender
	foreach ($entry in $script:Prompts) {
		if ($Collapsed -and $entry.Collapsible) { continue }
		$render = $entry.Definition.Render
		if ($render) { & $render $entry.Options }
	}
	Complete-QtmTopline
}

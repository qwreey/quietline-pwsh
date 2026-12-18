# librender - the buffer a prompt is put together in.
#
#   -> err! 1 (Command not found) 12s taken      result line    Add-QtmResult
#   ________________________________________     top line       grows above Add-QtmContent
#   | user @ host : ~/Des/project [main +1 !2]   content line   Add-QtmContent
#   |$                                           prompt line    Add-QtmPrompt
#
# A piece of the content line is put with the color of the top line above it.
# Neighbours that share a top color share one run of the top line.

$script:ESC   = [string][char]27
$script:RESET = "$ESC[0m"
$script:EOL   = "$ESC[K"

$script:ColorCache = @{}

# Plain parameters, here and in libprompt: one with attributes makes the
# function several times slower to call, and a config file calls these a lot.
function Get-QuietlineColor([string]$Hex, [switch]$Bold) {
	<# .SYNOPSIS The escape sequence of a #RRGGBB text color, to give a prompt as one of its colors. #>
	$key = "$Hex$Bold"
	$hit = $script:ColorCache[$key]
	if ($hit) { return $hit }

	$digits = $Hex.TrimStart('#')
	$red   = [Convert]::ToInt32($digits.Substring(0, 2), 16)
	$green = [Convert]::ToInt32($digits.Substring(2, 2), 16)
	$blue  = [Convert]::ToInt32($digits.Substring(4, 2), 16)

	$seq = "$ESC[38;2;$red;$green;${blue}m"
	if ($Bold) { $seq = "$ESC[1m$seq" }
	$script:ColorCache[$key] = $seq

	return $seq
}

# Terminal cells a string takes: 2 for Hangul / CJK / fullwidth, 1 otherwise.
function Get-QtmWidth([string]$Text) {
	$width = 0

	foreach ($char in $Text.ToCharArray()) {
		$codePoint = [int]$char

		# Below the first wide block
		if ($codePoint -lt 0x1100) { $width++ }
		# Low half of a surrogate pair, counted with the high half
		elseif ($codePoint -ge 0xDC00 -and $codePoint -le 0xDFFF) { }
		# High half of a surrogate pair: emoji and CJK extensions, taken as wide
		elseif ($codePoint -ge 0xD800 -and $codePoint -le 0xDBFF) { $width += 2 }
		# Hangul, CJK and fullwidth blocks
		elseif (($codePoint -le 0x115F) -or
			($codePoint -ge 0x2E80 -and $codePoint -le 0xA4CF) -or
			($codePoint -ge 0xAC00 -and $codePoint -le 0xD7A3) -or
			($codePoint -ge 0xF900 -and $codePoint -le 0xFAFF) -or
			($codePoint -ge 0xFE30 -and $codePoint -le 0xFE4F) -or
			($codePoint -ge 0xFF00 -and $codePoint -le 0xFF60) -or
			($codePoint -ge 0xFFE0 -and $codePoint -le 0xFFE6)) { $width += 2 }
		# Anything between or above those blocks
		else { $width++ }
	}

	return $width
}

# Empties the buffer: no line has text, no run of the top line is open.
function Clear-QtmRender {
	$script:RenderResult  = New-Object System.Text.StringBuilder
	$script:RenderTop     = New-Object System.Text.StringBuilder
	$script:RenderContent = New-Object System.Text.StringBuilder
	$script:RenderPrompt  = New-Object System.Text.StringBuilder
	$script:RenderSign    = $null
	$script:RenderWidth   = 0
	$script:RunColor      = ''
	$script:RunLength     = 0
}

# Writes the open run of the top line into the buffer and closes it.
function Complete-QtmTopline {
	if ($script:RunLength -gt 0) {
		[void]$script:RenderTop.Append($script:RunColor)
		[void]$script:RenderTop.Append($script:Config.GlyphTop * $script:RunLength)
		$script:RunLength = 0
	}
}

# Puts text on the content line and grows the top line above it to match.
# An empty TopColor means the plain top line color; empty text puts nothing.
function Add-QtmContent([string]$TopColor, [string]$Style, [string]$Text) {
	if (-not $Text) { return }
	if (-not $TopColor) { $TopColor = $script:Config.ColorTopline }
	if ($TopColor -ne $script:RunColor) {
		Complete-QtmTopline
		$script:RunColor = $TopColor
	}
	$width = Get-QtmWidth $Text
	$script:RunLength   += $width
	$script:RenderWidth += $width
	[void]$script:RenderContent.Append($Style).Append($Text).Append($script:RESET)
}

# Puts text, colors and all, on the result line.
function Add-QtmResult([string]$Text) {
	[void]$script:RenderResult.Append($Text)
}

# Puts text, colors and all, on the prompt line.
# With ErrorText the text is the sign the line ends in: the line editor swaps
# it for ErrorText while what is typed does not parse.
function Add-QtmPrompt([string]$Text, [string]$ErrorText) {
	[void]$script:RenderPrompt.Append($Text)
	if ($ErrorText) { $script:RenderSign = @($Text, $ErrorText) }
}

# The buffer as the text of a prompt. RenderLines is left holding the count
# of lines above the prompt line.
function Get-QtmRender {
	$script:RenderLines = 2
	$out = New-Object System.Text.StringBuilder

	if ($script:RenderResult.Length -gt 0) {
		[void]$out.Append($script:Config.ResultPrefix).Append($script:RESET)
		[void]$out.Append($script:RenderResult.ToString()).Append($script:EOL).Append("`n")
		$script:RenderLines = 3
	}
	[void]$out.Append($script:RenderTop.ToString()).Append($script:RESET).Append($script:EOL).Append("`n")
	[void]$out.Append($script:RenderContent.ToString()).Append($script:EOL).Append("`n")
	[void]$out.Append($script:RenderPrompt.ToString())

	return $out.ToString()
}

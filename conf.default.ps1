# The default look of quietline: the colors, then the prompts in the order
# they are drawn. Enable-Quietline runs this file unless it is given another.
#
# To change the look afterwards there is no need to copy it:
#
#   (Get-QuietlinePrompt git).Options.Staged = 'S'      one option of one prompt
#   Remove-QuietlinePrompt hostname, at                 prompts off the line
#   Clear-QuietlinePrompt; Add-QuietlinePrompt ...      a line of your own
#
# Every option of a prompt, with its default, is at the top of its file in
# prompts\.

# Colors of a prompt that is given none, and the start of the result line
$config = Get-QuietlineConfig
$config.ColorSymbol  = Get-QuietlineColor '#6F6F6F' -Bold
$config.ColorTopline = Get-QuietlineColor '#4E4E4E'
$config.ResultPrefix = (Get-QuietlineColor '#FFD700') + [char]0x2192 + ' '

# Bar down the left, and the sign typing starts after
$bar = [string][char]0x258D
Add-QuietlinePrompt prefix @{
	Content        = "$bar "
	Prompt         = $bar
	LineColor      = Get-QuietlineColor '#444444'
	Sign           = '$ '
	SignAdmin      = '# '
	SignColor      = Get-QuietlineColor '#5F8700'
	SignErrorColor = Get-QuietlineColor '#FF5F5F'
}

# Exit code
Add-QuietlinePrompt exitcode @{
	ContentColor = Get-QuietlineColor '#FF5F00'
	ErrPrefix    = 'err! '
	ErrSuffix    = ' '
	OkContent    = 'ok! '
	HideOk       = $true
}

# What the exit code means
Add-QuietlinePrompt exitmean @{
	ContentColor = Get-QuietlineColor '#FF0000'
	Prefix       = '('
	Suffix       = ') '
}

# Stopwatch of the command that just ran
Add-QuietlinePrompt duration @{
	ContentColor = Get-QuietlineColor '#FFFF00'
	Suffix       = ' taken '
	Decimals     = 0
	ThresholdMs  = 10000
}

# Mark of an SSH session
Add-QuietlinePrompt ssh @{
	ContentColor = Get-QuietlineColor '#BCD45C'
	Symbol       = '=> '
	NotSymbol    = ''
}

# User and host, the first to go when the window is narrow
Add-QuietlinePrompt username -Collapsible @{
	ContentColor = Get-QuietlineColor '#FF0000'
	ToplineColor = Get-QuietlineColor '#D70000'
}
Add-QuietlinePrompt symbol -As at -Collapsible @{ Content = ' @ ' }
Add-QuietlinePrompt hostname -Collapsible @{
	ContentColor = Get-QuietlineColor '#FFAF00'
	ToplineColor = Get-QuietlineColor '#D78700'
}
Add-QuietlinePrompt symbol -As colon -Collapsible @{ Content = ' : ' }

# Working directory
Add-QuietlinePrompt pwd @{
	DirnameColor = Get-QuietlineColor '#698EFF' -Bold
	SlashColor   = Get-QuietlineColor '#5373D4'
	ToplineColor = Get-QuietlineColor '#5F5FFF'
	ShortLength  = 3
	Suffix       = ' '
}

# Node.js version
Add-QuietlinePrompt node @{
	ContentColor = Get-QuietlineColor '#80BD01'
	Prefix       = 'njs='
	Suffix       = ' '
}

# Git branch and counts
Add-QuietlinePrompt git @{
	ContentColor = Get-QuietlineColor '#D2EC59'
	ToplineColor = Get-QuietlineColor '#C7E155'
	Lbrace       = '['
	Rbrace       = '] '
	Staged       = '+'
	Changed      = '!'
	Untracked    = '?'
	Behind       = [string][char]0x2193
	Ahead        = [string][char]0x2191
	Stashed      = '*'
	Conflicts    = '#'
}

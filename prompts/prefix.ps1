# prefix - the bar down the left of the content line and the prompt line,
# and the sign typing starts after.

$script:IsAdmin = $false
try {
	$identity = [Security.Principal.WindowsIdentity]::GetCurrent()
	$script:IsAdmin = (New-Object Security.Principal.WindowsPrincipal $identity).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
} catch { }

@{
	Defaults = {
		@{
			Content        = [string][char]0x258D + ' '   # left of the content line
			Prompt         = [string][char]0x258D         # left of the prompt line
			LineColor      = $script:Config.ColorSymbol
			Sign           = '$ '
			SignAdmin      = '# '                         # in an elevated shell
			SignColor      = $script:Config.ColorSymbol
			SignErrorColor = $script:Config.ColorSymbol   # while what is typed does not parse
		}
	}

	Render = {
		param($options)
		$sign = $options.Sign
		if ($script:IsAdmin) { $sign = $options.SignAdmin }

		Add-QtmContent '' $options.LineColor $options.Content
		Add-QtmPrompt ($options.LineColor + $options.Prompt)
		Add-QtmPrompt ($options.SignColor + $sign + $script:RESET) ($options.SignErrorColor + $sign + $script:RESET)
	}
}

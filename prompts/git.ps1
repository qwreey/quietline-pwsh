# git - the branch, and a count for each kind of change, in brackets.
#
# "git status" is started for every new prompt and not waited for, as in
# quietline-fish: the prompt is drawn with what is known - the last answer,
# or just the branch - and drawn again when the answer is in and differs.
# TimeoutMs above 0 waits that long first, for a prompt that is right at once.

Import-QtmLibrary 'git-info'

# Everything of an answer that the prompt shows, as one string to compare.
function script:Get-QtmGitDrawn($Info) {
	if (-not $Info) { return '' }
	return ($Info.Branch, $Info.Staged, $Info.Changed, $Info.Untracked, $Info.Behind, $Info.Ahead, $Info.Stashed, $Info.Conflicts) -join ' '
}

@{
	Defaults = {
		@{
			ContentColor      = $script:Config.ColorSymbol
			ToplineColor      = $script:Config.ColorTopline
			Lbrace            = '['
			Rbrace            = '] '
			BraceColor        = $script:Config.ColorSymbol
			BraceToplineColor = $script:Config.ColorTopline
			TimeoutMs         = 0

			# The sign before each count; an empty one leaves the count out.
			Staged            = '+'
			Changed           = '!'
			Untracked         = '?'
			Behind            = [string][char]0x2193
			Ahead             = [string][char]0x2191
			Stashed           = '*'
			Conflicts         = '#'
		}
	}

	OnPrompt = {
		param($options)
		Update-QtmGitStatus $options.TimeoutMs
	}

	OnIdle = {
		param($options)
		if (-not $script:GitPending -or -not (Complete-QtmGitStatus)) { return $false }
		return (Get-QtmGitDrawn (Get-QtmGitInfo)) -ne $script:GitDrawn
	}

	Render = {
		param($options)
		$info = Get-QtmGitInfo
		$script:GitDrawn = Get-QtmGitDrawn $info
		if (-not $info) { return }
		$top = $options.ToplineColor
		$style = $options.ContentColor

		Add-QtmContent $options.BraceToplineColor $options.BraceColor $options.Lbrace
		Add-QtmContent $top $style $info.Branch
		foreach ($kind in 'Staged', 'Changed', 'Untracked', 'Behind', 'Ahead', 'Stashed', 'Conflicts') {
			$sign = $options[$kind]
			if ($sign -and $info[$kind] -gt 0) { Add-QtmContent $top $style (' ' + $sign + $info[$kind]) }
		}
		Add-QtmContent $options.BraceToplineColor $options.BraceColor $options.Rbrace
	}
}

# exitcode - on the result line, the exit code of a command that failed.

@{
	Defaults = {
		@{
			ContentColor = $script:Config.ColorSymbol
			ErrPrefix    = 'err! '
			ErrSuffix    = ' '      # after the code; a PowerShell error has no code and gets neither
			OkContent    = 'ok! '
			HideOk       = $false   # say nothing after a command that worked
		}
	}

	Render = {
		param($options)
		$last = $script:Last

		if ($last.Ok) {
			if (-not $options.HideOk) { Add-QtmResult ($options.ContentColor + $options.OkContent + $script:RESET) }
			return
		}

		$text = $options.ErrPrefix
		if ($null -ne $last.Code) { $text += [string]$last.Code + $options.ErrSuffix }
		Add-QtmResult ($options.ContentColor + $text + $script:RESET)
	}
}

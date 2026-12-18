# ssh - a mark when the shell is at the far end of an SSH connection.

@{
	Defaults = {
		@{
			ContentColor = $script:Config.ColorSymbol
			Symbol       = '=> '
			NotSymbol    = ''      # shown when it is not
		}
	}

	Render = {
		param($options)
		$text = $options.NotSymbol
		if ($env:SSH_CONNECTION -or $env:SSH_CLIENT -or $env:SSH_TTY) { $text = $options.Symbol }
		Add-QtmContent '' $options.ContentColor $text
	}
}

# username - who the shell runs as.

@{
	Defaults = {
		@{
			ContentColor = $script:Config.ColorSymbol
			ToplineColor = $script:Config.ColorTopline
			Override     = ''   # shown in place of the name, when not empty
		}
	}

	Render = {
		param($options)
		$name = $options.Override
		if (-not $name) { $name = $env:USERNAME }
		Add-QtmContent $options.ToplineColor $options.ContentColor $name
	}
}

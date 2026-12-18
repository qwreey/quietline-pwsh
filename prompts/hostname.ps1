# hostname - the name of the machine, in lower case.

$script:HostName = [Environment]::MachineName.ToLowerInvariant()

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
		if (-not $name) { $name = $script:HostName }
		Add-QtmContent $options.ToplineColor $options.ContentColor $name
	}
}

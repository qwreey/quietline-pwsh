# symbol - a piece of fixed text, to go between two other prompts.

@{
	Defaults = {
		@{
			Content      = ''
			ContentColor = $script:Config.ColorSymbol
			ToplineColor = $script:Config.ColorTopline
		}
	}

	Render = {
		param($options)
		Add-QtmContent $options.ToplineColor $options.ContentColor $options.Content
	}
}

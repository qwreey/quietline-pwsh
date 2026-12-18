# duration - on the result line, how long a slow command took.

# A time span in words, largest unit first: "1h 2m 3s", "2m 3s" or "3s".
# Seconds are cut, not rounded, to Decimals places.
function script:Format-QtmDuration([TimeSpan]$Span, [int]$Decimals) {
	$seconds = [string]$Span.Seconds
	if ($Decimals -gt 0) {
		$scale = [Math]::Pow(10, $Decimals)
		$cut = [Math]::Floor(($Span.TotalSeconds % 60) * $scale) / $scale
		$seconds = $cut.ToString("F$Decimals", [Globalization.CultureInfo]::InvariantCulture)
	}

	$hours = [Math]::Floor($Span.TotalHours)
	if ($hours -ge 1) { return "${hours}h $($Span.Minutes)m ${seconds}s" }
	if ($Span.Minutes -ge 1) { return "$($Span.Minutes)m ${seconds}s" }
	return "${seconds}s"
}

@{
	Defaults = {
		@{
			ContentColor = $script:Config.ColorSymbol
			Prefix       = ''
			Suffix       = ' taken '
			Decimals     = 0
			ThresholdMs  = 10   # a command has to run this long to be mentioned
		}
	}

	Render = {
		param($options)
		$took = $script:Last.Duration
		if ($took.TotalMilliseconds -lt $options.ThresholdMs) { return }

		$text = $options.Prefix + (Format-QtmDuration $took $options.Decimals) + $options.Suffix
		Add-QtmResult ($options.ContentColor + $text + $script:RESET)
	}
}

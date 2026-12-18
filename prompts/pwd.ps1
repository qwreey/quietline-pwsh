# pwd - the working directory. Every directory but the last is cut short;
# the root of the repository is underlined and never cut.

Import-QtmLibrary 'git-info'

# A path cut into its names: home becomes ~, a UNC path keeps // as Prefix.
function script:Split-QtmPath([string]$Path) {
	$userHome = [Environment]::GetFolderPath('UserProfile')
	$prefix = ''
	if ($userHome -and ($Path -eq $userHome -or $Path.StartsWith($userHome + '\', [StringComparison]::OrdinalIgnoreCase))) {
		$Path = '~' + $Path.Substring($userHome.Length)
	} elseif ($Path.StartsWith('\\')) {
		$prefix = '//'
	}
	$parts = @($Path -split '[\\/]' | Where-Object { $_ })
	return @{ Prefix = $prefix; Parts = $parts }
}

# A directory name as it is shown when it is not the last: its first
# Length characters, one more for a dot directory that would be only a dot.
function script:Get-QtmShortName([string]$Name, [int]$Length) {
	if ($Name -eq '~' -or $Name.Length -le $Length) { return $Name }
	if ($Length -eq 1 -and $Name[0] -eq '.') { return $Name.Substring(0, 2) }
	return $Name.Substring(0, $Length)
}

@{
	Defaults = {
		@{
			DirnameColor       = $script:Config.ColorSymbol
			SlashColor         = $script:Config.ColorSymbol
			ToplineColor       = $script:Config.ColorTopline
			ShortLength        = 3     # characters kept of every directory but the last
			Separator          = '/'
			Prefix             = ''
			PrefixToplineColor = ''
			Suffix             = ' '
			SuffixToplineColor = $script:Config.ColorTopline
		}
	}

	Render = {
		param($options)
		$top = $options.ToplineColor
		$dirStyle = $options.DirnameColor
		$slashStyle = $options.SlashColor
		$location = $script:Location

		Add-QtmContent $options.PrefixToplineColor '' $options.Prefix

		if (-not $location.IsFileSystem) {
			# The registry, a certificate store: put whole
			Add-QtmContent $top $dirStyle $location.Path
		} else {
			# Find which name is the repository root
			$split = Split-QtmPath $location.Path
			$parts = $split.Parts
			$rootIndex = -1
			$repo = Get-QtmRepo
			if ($repo) { $rootIndex = (Split-QtmPath $repo.Root).Parts.Count - 1 }

			# Put the names with separators between them
			if ($split.Prefix) { Add-QtmContent $top $slashStyle $split.Prefix }
			for ($i = 0; $i -lt $parts.Count; $i++) {
				$name = $parts[$i]
				if ($i -gt 0) { Add-QtmContent $top $slashStyle $options.Separator }
				if ($i -eq $rootIndex) {
					Add-QtmContent $top "$dirStyle$ESC[4m" $name
				} elseif ($i -eq $parts.Count - 1) {
					Add-QtmContent $top $dirStyle $name
				} else {
					Add-QtmContent $top $dirStyle (Get-QtmShortName $name $options.ShortLength)
				}
			}

			# "C:" alone reads as a drive, not a directory.
			if ($parts.Count -eq 1 -and $parts[0].EndsWith(':')) { Add-QtmContent $top $slashStyle $options.Separator }
		}

		Add-QtmContent $options.SuffixToplineColor '' $options.Suffix
	}
}

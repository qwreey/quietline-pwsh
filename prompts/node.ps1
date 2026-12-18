# node - the version of Node.js, inside a project that has a package.json.

$script:NodeProject  = $false
$script:NodeVersions = @{}   # path of node -> its version

# The version of the node that PATH leads to, '' when there is none.
# node is asked once for each place it is found in. A version manager that
# stands one file in for every version is therefore asked only once.
function script:Get-QtmNodeVersion {
	$exe = ''
	foreach ($dir in $env:PATH -split ';') {
		if (-not $dir) { continue }
		foreach ($name in 'node.exe', 'node.cmd') {
			try { $candidate = [IO.Path]::Combine($dir, $name) } catch { continue }
			if ([IO.File]::Exists($candidate)) { $exe = $candidate; break }
		}
		if ($exe) { break }
	}
	if (-not $exe) { return '' }

	if (-not $script:NodeVersions.ContainsKey($exe)) {
		$version = ''
		try { $version = [string](& $exe --version 2>$null | Select-Object -First 1) } catch { }
		$script:NodeVersions[$exe] = $version.Trim().TrimStart('v')
	}
	return $script:NodeVersions[$exe]
}

@{
	Defaults = {
		@{
			ContentColor = $script:Config.ColorSymbol
			ToplineColor = $script:Config.ColorTopline
			Prefix       = 'njs='
			Suffix       = ' '
		}
	}

	OnPwd = {
		param($options)
		$script:NodeProject = $false
		if (-not $script:Location.IsFileSystem) { return }

		$dir = $script:Location.Path
		while ($dir) {
			if ([IO.File]::Exists([IO.Path]::Combine($dir, 'package.json'))) { $script:NodeProject = $true; return }
			$parent = [IO.Path]::GetDirectoryName($dir)
			if ($parent -eq $dir) { return }
			$dir = $parent
		}
	}

	Render = {
		param($options)
		if (-not $script:NodeProject) { return }
		$version = Get-QtmNodeVersion
		if (-not $version) { return }
		Add-QtmContent $options.ToplineColor $options.ContentColor ($options.Prefix + $version + $options.Suffix)
	}
}

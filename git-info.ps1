# git-info - what the prompts that look at a repository share: where its
# root is, the branch HEAD names, and a "git status" that is not waited for.
#
# This file is read from inside a function, so everything in it is put in
# the scope of the module by name.

$script:GitExe     = $null
$script:GitPending = $null   # status still running: @{ Process; Task; Root }
$script:GitCache   = @{}     # worktree root -> last parsed status

# The repository a directory is in: its worktree root and its git dir.
# Found by walking up, so no process is started for this. $null outside one.
function script:Find-QtmGitRoot([string]$Path) {
	$dir = $Path
	while ($dir) {
		$dot = [IO.Path]::Combine($dir, '.git')
		if ([IO.Directory]::Exists($dot)) {
			return @{ Root = $dir; GitDir = $dot }
		}

		if ([IO.File]::Exists($dot)) {
			# A worktree or submodule: ".git" is a file that names the git dir.
			try {
				$line = [IO.File]::ReadAllText($dot).Trim()
				if ($line.StartsWith('gitdir:')) {
					$target = $line.Substring(7).Trim()
					if (-not [IO.Path]::IsPathRooted($target)) { $target = [IO.Path]::Combine($dir, $target) }
					return @{ Root = $dir; GitDir = [IO.Path]::GetFullPath($target) }
				}
			} catch { }
			return $null
		}

		# Step up to the parent directory
		$parent = [IO.Path]::GetDirectoryName($dir)
		if (-not $parent -or $parent -eq $dir) { break }
		$dir = $parent
	}

	return $null
}

# The repository the shell is in, $null outside one.
# Worked out once for a prompt, whichever of the prompts asks first.
function script:Get-QtmRepo {
	$location = $script:Location
	if (-not $location.IsFileSystem) { return $null }
	if (-not $location.ContainsKey('Repo')) { $location.Repo = Find-QtmGitRoot $location.Path }
	return $location.Repo
}

# The path of the git executable, '' when there is none.
# Looked up once and remembered for the session.
function script:Get-QtmGitExe {
	if ($null -eq $script:GitExe) {
		$cmd = Get-Command git -CommandType Application -ErrorAction SilentlyContinue | Select-Object -First 1
		if ($cmd) { $script:GitExe = $cmd.Source } else { $script:GitExe = '' }
	}
	return $script:GitExe
}

# The branch as HEAD names it, read straight from the file.
# This is what is drawn while status has not answered yet.
function script:Get-QtmGitHead($Repo) {
	try {
		$head = [IO.File]::ReadAllText([IO.Path]::Combine($Repo.GitDir, 'HEAD')).Trim()
		if ($head.StartsWith('ref: refs/heads/')) { return $head.Substring(16) }
		if ($head.StartsWith('ref: ')) { return $head.Substring(5) }
		if ($head.Length -ge 7) { return '@' + $head.Substring(0, 7) }
	} catch { }
	return ''
}

# Starts git status without waiting for it: @{ Process; Task; Root }.
# Task ends with the whole output. $null when git is missing or fails to start.
function script:Start-QtmGitStatus($Repo, [string]$Cwd) {
	$exe = Get-QtmGitExe
	if (-not $exe) { return $null }

	try {
		$psi = New-Object System.Diagnostics.ProcessStartInfo
		$psi.FileName = $exe
		$psi.Arguments = '--no-optional-locks status --porcelain=v2 --branch --show-stash'
		$psi.WorkingDirectory = $Cwd
		$psi.UseShellExecute = $false
		$psi.CreateNoWindow = $true
		$psi.RedirectStandardOutput = $true
		$psi.RedirectStandardError = $true
		$psi.StandardOutputEncoding = [Text.Encoding]::UTF8

		$process = [System.Diagnostics.Process]::Start($psi)
		# stderr is drained too, or a chatty failure would block on a full pipe.
		[void]$process.StandardError.ReadToEndAsync()

		return @{
			Process = $process
			Task    = $process.StandardOutput.ReadToEndAsync()
			Root    = $Repo.Root
		}
	} catch {
		return $null
	}
}

# The branch and the counts that "status --porcelain=v2" output reports.
function script:ConvertFrom-QtmGitStatus([string]$Text) {
	$info = @{ Branch = ''; Staged = 0; Changed = 0; Untracked = 0; Behind = 0; Ahead = 0; Stashed = 0; Conflicts = 0 }
	$oid = ''

	foreach ($line in $Text -split "`n") {
		if ($line.Length -lt 2) { continue }
		switch ($line[0]) {
			# Header: branch, commit, ahead and behind, stash
			'#' {
				if ($line.StartsWith('# branch.head ')) { $info.Branch = $line.Substring(14).Trim() }
				elseif ($line.StartsWith('# branch.oid ')) { $oid = $line.Substring(13).Trim() }
				elseif ($line.StartsWith('# branch.ab ')) {
					$ab = $line.Substring(12).Trim() -split ' '
					if ($ab.Count -ge 2) {
						$info.Ahead  = [Math]::Abs([int]$ab[0])
						$info.Behind = [Math]::Abs([int]$ab[1])
					}
				}
				elseif ($line.StartsWith('# stash ')) { $info.Stashed = [int]$line.Substring(8).Trim() }
			}
			# Untracked file
			'?' { $info.Untracked++ }
			# Unmerged file
			'u' { $info.Conflicts++ }
			# Changed or renamed file: index state, then worktree state
			{ $_ -eq '1' -or $_ -eq '2' } {
				if ($line.Length -ge 4) {
					if ($line[2] -ne '.') { $info.Staged++ }
					if ($line[3] -ne '.') { $info.Changed++ }
				}
			}
		}
	}

	# A detached HEAD is shown by its commit
	if ($info.Branch -eq '(detached)') {
		if ($oid.Length -ge 7) { $info.Branch = '@' + $oid.Substring(0, 7) } else { $info.Branch = '@' }
	}

	return $info
}

# Takes the answer of a finished status. True if there was one to take.
function script:Complete-QtmGitStatus {
	$pending = $script:GitPending
	if (-not $pending -or -not $pending.Task.IsCompleted) { return $false }
	$script:GitPending = $null
	try {
		if ($pending.Process.ExitCode -eq 0 -and -not $pending.Task.IsFaulted) {
			$script:GitCache[$pending.Root] = ConvertFrom-QtmGitStatus $pending.Task.Result
		}
	} catch { }
	try { $pending.Process.Dispose() } catch { }
	return $true
}

# Starts a status for the repository the shell is in and gives it WaitMs to
# answer. One that misses that keeps running; Complete-QtmGitStatus takes
# its answer later. Once for a prompt, however many prompts ask.
function script:Update-QtmGitStatus([int]$WaitMs) {
	$repo = Get-QtmRepo
	if (-not $repo -or $script:Location.GitAsked) { return }
	$script:Location.GitAsked = $true

	# Still running from the previous prompt: whatever it says will be out of date.
	if ($script:GitPending -and -not (Complete-QtmGitStatus)) {
		try { if (-not $script:GitPending.Process.HasExited) { $script:GitPending.Process.Kill() } } catch { }
		$script:GitPending = $null
	}

	$script:GitPending = Start-QtmGitStatus $repo $script:Location.Path
	if ($script:GitPending) {
		try { [void]$script:GitPending.Task.Wait($WaitMs) } catch { }
		[void](Complete-QtmGitStatus)
	}
}

# What is known of the repository the shell is in right now: the last
# answer of status, or just the branch from HEAD before the first answer.
# $null outside a repository.
function script:Get-QtmGitInfo {
	$repo = Get-QtmRepo
	if (-not $repo) { return $null }

	$info = $script:GitCache[$repo.Root]
	$head = Get-QtmGitHead $repo
	if ($info) {
		# HEAD is read on every prompt, so the branch is right even over stale counts.
		if ($script:GitPending -and $head) { $info.Branch = $head }
		return $info
	}

	# No answer for this repository yet
	if ($head) { return @{ Branch = $head; Staged = 0; Changed = 0; Untracked = 0; Behind = 0; Ahead = 0; Stashed = 0; Conflicts = 0 } }

	return $null
}

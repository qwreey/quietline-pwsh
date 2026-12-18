# exitmean - on the result line, what the exit code of a failed command means.
#
# Windows reports a crash as an NTSTATUS; tools built on msys keep the
# POSIX 128+signal convention.

# What an exit code means in words, '' for one that is not known.
function script:Get-QtmExitMeaning([int]$Code) {
	switch ($Code) {
		# NTSTATUS of a crash
		-1073741510 { return 'Interrupted' }         # 0xC000013A
		-1073741819 { return 'Access violation' }    # 0xC0000005
		-1073741571 { return 'Stack overflow' }      # 0xC00000FD
		-1073740791 { return 'Aborted' }             # 0xC0000409
		-1073741515 { return 'DLL not found' }       # 0xC0000135
		-1073741676 { return 'Arithmetic error' }    # 0xC0000094

		# Shell exit codes, 128+signal among them
		9009 { return 'Command not found' }
		126  { return 'Command cannot execute' }
		127  { return 'Command not found' }
		129  { return 'Hangup' }
		130  { return 'Interrupted' }
		131  { return 'Quit' }
		134  { return 'Aborted' }
		137  { return 'Killed' }
		139  { return 'Segmentation fault' }
		141  { return 'Pipe error' }
		143  { return 'Terminated' }
	}

	return ''
}

@{
	Defaults = {
		@{
			ContentColor = $script:Config.ColorSymbol
			Prefix       = '('
			Suffix       = ') '
		}
	}

	Render = {
		param($options)
		$last = $script:Last
		if ($last.Ok) { return }

		$meaning = ''
		if ($last.Error) {
			if ($last.Error.Exception -is [System.Management.Automation.CommandNotFoundException]) { $meaning = 'Command not found' }
		} elseif ($null -ne $last.Code) {
			$meaning = Get-QtmExitMeaning $last.Code
		}
		if (-not $meaning) { return }

		Add-QtmResult ($options.ContentColor + $options.Prefix + $meaning + $options.Suffix + $script:RESET)
	}
}

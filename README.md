# quietline-pwsh

PowerShell용 프롬프트예요. fish용인 [quietline-fish](https://github.com/qwreey/quietline-fish)를 옮긴 것이고, 구조도 같아요.

```
▁▁▁▁▁▁▁▁▁▁▁▁▁▁▁▁▁▁▁▁▁▁▁▁▁▁▁▁▁▁▁▁▁▁▁▁▁▁▁▁▁▁▁▁▁▁▁
▍ user @ host : ~/Des/project/src [main +1 !2 ?3]
▍$
```

Windows에 들어 있는 PowerShell 5.1과 PowerShell 7에서 돌아가요. 따로 깔 것은 없어요. git 정보는 `git`이 PATH에 있을 때만 나와요.


## 뭐가 보여요?

| 보이는 것 | 뜻 |
|---|---|
| `user @ host` | 사용자와 컴퓨터 이름. 창이 좁으면 빠져요 |
| `~/Des/project/src` | 지금 위치. 중간 폴더는 3글자로 줄이고, git 저장소의 루트에는 밑줄을 그어요 |
| `[main +1 !2 ?3]` | 브랜치, 그리고 스테이징된 것 `+`, 고친 것 `!`, 새 파일 `?`, 뒤처짐 `↓`, 앞섬 `↑`, 스태시 `*`, 충돌 `#` |
| `njs=22.1.0` | `package.json`이 있는 폴더에서 node 버전 |
| `$` | 관리자 권한이면 `#`. 입력에 문법 오류가 있으면 빨간색 |
| `→ err! 1` | 직전 명령이 실패했을 때. 종료 코드와, 아는 코드면 그 뜻 |
| `→ 12s taken` | 직전 명령이 10초 넘게 걸렸을 때 |

git 정보는 기다리지 않아요. 프롬프트를 먼저 그리고, git의 답이 와서 달라졌으면 다시 그려요.


## 어떻게 써요?

받아서 PowerShell 프로필(`$PROFILE`)에 두 줄을 넣어요.

```powershell
git clone https://github.com/qwreey/quietline-pwsh "$HOME\.config\quietline-pwsh"
```

```powershell
Import-Module "$HOME\.config\quietline-pwsh\quietline.psm1"
Enable-Quietline
```

mise(도구 버전 관리자)처럼 프롬프트를 감싸는 도구를 쓴다면 그보다 먼저 넣어요.


## 어떻게 바꿔요?

프롬프트는 조각(사용자 이름, 위치, git 같은 것 하나하나)을 순서대로 늘어놓은 거예요. `Enable-Quietline` 뒤에 바꿔요.

```powershell
# 조각 하나의 옵션 바꾸기
(Get-QuietlinePrompt pwd).Options.ShortLength = 1
(Get-QuietlinePrompt git).Options.Staged = 'S'
(Get-QuietlinePrompt pwd).Options.DirnameColor = Get-QuietlineColor '#87AFFF' -Bold

# 조각 빼기: 컴퓨터 이름과 그 앞의 " @ "
Remove-QuietlinePrompt hostname, at

# 처음부터 내 배치로
Clear-QuietlinePrompt
Add-QuietlinePrompt prefix
Add-QuietlinePrompt pwd @{ ShortLength = 1 }
Add-QuietlinePrompt git
```

- **조각의 옵션 전체**: `prompts/` 안 그 조각 파일 맨 위 `Defaults`에 기본값과 함께 있어요.
- **지금 놓인 조각 이름**: `Get-QuietlinePrompt | ForEach-Object { $_.Name }`으로 봐요.
- **배치를 통째로 바꾸기**: `conf.default.ps1`을 복사해 고치고 `Enable-Quietline -Config <그 파일>`로 불러요.
- **git을 기다리게 하기**: `(Get-QuietlinePrompt git).Options.TimeoutMs = 150`으로 두면 그만큼 기다렸다가 그려서, 처음부터 맞는 숫자가 나와요.


## 조각을 새로 만들려면요?

조각은 표 하나를 돌려주는 파일이에요. `Defaults`는 옵션과 기본값, `Render`는 그릴 때마다 불리는 블록이에요.

```powershell
# clock.ps1
@{
	Defaults = {
		@{ Format = 'HH:mm' }
	}

	Render = {
		param($options)
		Add-QtmContent $script:Config.ColorTopline $script:Config.ColorSymbol ((Get-Date -Format $options.Format) + ' ')
	}
}
```

아무 폴더에나 두고, 그 폴더를 알려 준 뒤 파일 이름으로 넣어요.

```powershell
(Get-QuietlineConfig).PromptPath += 'C:\my-prompts'
Add-QuietlinePrompt clock
```

`Render` 말고도 불리는 때가 셋 있어요.

| 블록 | 불리는 때 |
|---|---|
| `OnPrompt` | 새 프롬프트마다 한 번 |
| `OnPwd` | 위치가 바뀌었을 때 |
| `OnIdle` | 키 입력을 기다리는 동안. 참을 돌려주면 프롬프트를 다시 그려요 |

쓰는 예는 `prompts/git.ps1`(셋 중 둘을 써요)과 `prompts/node.ps1`에 있어요.


## 안에 뭐가 들어 있어요?

| 파일 | 하는 일 | quietline-fish에서 |
|---|---|---|
| `conf.default.ps1` | 기본 색과 조각 배치 | `conf.d/00-qtm_conf_default.fish` |
| `libprompt.ps1` | 조각 목록, 조각이 불리는 시점 | `libprompt/` |
| `librender.ps1` | 조각이 글자를 올려놓는 버퍼 | `librender/` |
| `prompts/<이름>.ps1` | 조각 하나 | `prompts/_qtm:prompt:<이름>.fish` |
| `git-info.ps1` | 저장소를 보는 조각들이 같이 쓰는 것 | `_qtm_git_info.fish` |
| `quietline.psm1` | 프롬프트 함수, 직전 명령의 상태, 다시 그리기 | `fish_prompt.fish`, `_qtm_init.fish` |

스크립트를 고친다면 ASCII로만 써 주세요. PowerShell 5.1은 BOM(파일 맨 앞의 인코딩 표시) 없는 스크립트를 시스템 코드 페이지로 읽어서, 한글이나 특수 문자가 섞이면 깨져요.


## 라이선스는요?

MIT예요. 전문은 [LICENSE](LICENSE)에 있어요.

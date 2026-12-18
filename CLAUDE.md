# quietline-pwsh

[quietline-fish](https://github.com/qwreey/quietline-fish)를 PowerShell로 옮긴 프롬프트입니다. 쓰는 법과 파일별 역할(원본과의 대응표)은 [README.md](README.md)에 있습니다.

## 항상 지킬 것

- **구조는 quietline-fish를 따름.** 화면에 보이는 것만 옮기지 않습니다: 조각마다 파일 하나(`prompts/`), 그리는 부분(`librender.ps1`), 조각 목록(`libprompt.ps1`), 배치와 색은 설정(`conf.default.ps1`). 원본에 새로 생긴 것을 옮길 때는 원본의 해당 파일을 먼저 읽습니다. 원본과 다르게 한 곳은 사용자에게 알립니다.
- **보이는 것을 더할 때는 조각 파일로.** `prompts/`에 파일을 만들고 `conf.default.ps1`에 놓습니다. 색, 기호, 문턱값은 조각의 `Defaults`에 옵션으로 둡니다.
- **이 폴더 밖의 것을 참조하지 않음.** 혼자 받아서 쓸 수 있어야 합니다. 이 저장소는 qwreey-pwsh에 서브모듈로 들어갑니다.
- **ASCII만, PowerShell 5.1에서 돌아가야 함.** 5.1이 BOM 없는 파일을 시스템 코드 페이지로 읽습니다. 특수 문자는 `[char]0x2581`처럼 코드 포인트로, 주석은 영어로 씁니다. 삼항 연산자, `??`, `&&`, `` `e ``를 쓰지 않습니다.
- **늦게 읽는 파일의 함수와 변수는 `script:`를 붙임.** 조각 파일과 `git-info.ps1`은 함수 안에서 dot-source되어, `function script:이름`으로 쓰지 않으면 그 함수가 끝날 때 사라집니다.
- **자주 불리는 공개 함수에 `[Parameter()]`를 쓰지 않음.** 호출이 몇 배 느려집니다.
- **구조 때문에 드는 비용은 재서 알림.** 파일 하나를 읽는 데 4~6ms가 듭니다. 느려진다고 말없이 파일을 합치지 않습니다.
- **README는 qwreey-voice의 어조로.** 질문 머리말, 해요체, 확인한 것만 사실로.

## 고친 뒤

시험은 qwreey-pwsh 저장소에 있습니다(`tests/headless.ps1`, `tests/interactive.ps1`). 그 저장소의 `CLAUDE.md`와 `docs/internals.md`(프롬프트의 동작 원리와 겪은 함정)를 봅니다. 5.1과 7 양쪽에서 돌립니다.

# Zeude Windows 설치·복구 (PowerShell · Node.js 런타임)

Windows는 WSL 없이 설치할 수 있습니다. macOS·WSL은 `install.sh`를 사용합니다.
공식 Windows 설치기: `https://github.com/Driving-Teacher/zeude-releases/releases/latest/download/install.ps1`

> 서명되지 않은 Go `.exe` 대신 서명된 `node.exe` + SHA256 검증된 `zeude-shim.mjs`를 사용해 Windows SmartScreen / Smart App Control 차단을 피합니다. 설치 시 구버전 `.exe` shim을 제거하고 `.cmd` 래퍼(`claude.cmd`, `zeude.cmd`, `Zeude Paseo.cmd`)를 생성합니다.

## 사전 확인

- **Node.js 18+** (`node -v`)와 **Claude Code** (`claude --version`)가 먼저 설치되어 있어야 합니다. (`SETUP.md`의 Windows 설치를 마치면 둘 다 준비됩니다.)
- PowerShell에서 실행합니다. Git Bash/CMD에서는 PowerShell을 열도록 안내합니다.
- Windows의 `$env:USERPROFILE\.zeude`와 WSL의 `~/.zeude`는 별도 설치입니다. 기존 WSL 설정을 옮기거나 지우지 않습니다.
- 실행 중인 Zeude 기반 Claude/Codex/Paseo 세션은 저장하고 닫은 뒤 설치합니다. 에이전트 자신이 shim으로 실행 중이면 사용자가 별도 PowerShell에서 설치하도록 안내합니다.
- **Paseo 먼저 설치 권장 (원샷 자동 연동)**: [paseo.sh/download](https://paseo.sh/download)에서 Paseo를 설치해 한 번 열었다 닫아둔(`~/.paseo/config.json` 생성) 뒤 이 설치기를 실행하면, Paseo가 Zeude(`node.exe` + `zeude-shim.mjs`)를 직접 거치도록 한 번에 자동 연결됩니다(기존 파일은 `~/.zeude/paseo-config-before-zeude.json`에 백업). Paseo를 나중에 설치했다면 설치기를 한 번 더 실행하세요.

## 빠른 설치 (사용자가 PowerShell에서 직접 실행)

```powershell
node -v
$env:ZEUDE_AGENT_KEY="<여기에_zd_키_붙여넣기>"
irm "https://github.com/Driving-Teacher/zeude-releases/releases/latest/download/install.ps1?check=$([DateTimeOffset]::UtcNow.ToUnixTimeSeconds())" | iex
```

> 키를 입력한 PowerShell 창은 설치 후 닫거나 `Remove-Item Env:ZEUDE_AGENT_KEY`로 정리하세요.

## 기존 설치 확인 (에이전트 자동 점검용)

```powershell
$zeudeRoot = Join-Path $env:USERPROFILE '.zeude'
$credentials = Join-Path $zeudeRoot 'credentials'
$zeudeCmd = Join-Path $zeudeRoot 'bin\zeude.cmd'
$zeudeShim = Join-Path $zeudeRoot 'bin\zeude-shim.mjs'
$agentKey = $null
if (Test-Path $credentials) {
    $keyLine = Get-Content $credentials | Where-Object { $_ -match '^agent_key=' } | Select-Object -First 1
    if ($keyLine) { $agentKey = $keyLine.Substring('agent_key='.Length).Trim() }
}
```

키와 credentials 내용은 출력하지 않습니다. 키가 있으면 아래 OTT 요청으로 유효성을 확인합니다. 네트워크 오류는 재시도하며 401/403일 때만 키 재발급을 안내합니다.

```powershell
$ott = Invoke-RestMethod -Method Post -Uri 'https://zeude.vercel.app/api/auth/ott' -ContentType 'application/json' -Body (@{agentKey=$agentKey} | ConvertTo-Json -Compress)
if (-not $ott.token) { throw 'Zeude authentication response has no token.' }
```

인증이 401/403으로 거절되면 `$agentKey = $null`로 비우고 새 키 입력 단계로 갑니다. 네트워크 오류일 때는 기존 키를 유지합니다.

키가 유효하고 `$zeudeCmd`와 `$zeudeShim`이 모두 있으면 `& $zeudeCmd doctor`를 실행하고 `$LASTEXITCODE`를 확인합니다. 진단이 성공하면 재설치 없이 아래 검증으로 갑니다. *(구버전 `zeude.exe`만 남아 있으면 아래 설치·복구 단계를 실행해 Node.js 런타임 버전으로 전환합니다.)*

## 필요한 경우에만 설치·복구

기존 키가 없거나 인증이 거절됐을 때만 초대 링크에서 새 키를 받도록 안내합니다. 키는 채팅 대신 사용자의 로컬 PowerShell에 입력합니다.

```powershell
if (-not $agentKey) {
    $secureKey = Read-Host 'Zeude agent key' -AsSecureString
    $agentKey = [Net.NetworkCredential]::new('', $secureKey).Password
}
if ($agentKey -notmatch '^zd_[A-Za-z0-9_-]+$') { throw 'Invalid Zeude agent key.' }
$nonce = [DateTimeOffset]::UtcNow.ToUnixTimeSeconds()
$installer = Join-Path ([IO.Path]::GetTempPath()) ([IO.Path]::GetRandomFileName() + '.ps1')
try {
    Invoke-WebRequest -Uri "https://github.com/Driving-Teacher/zeude-releases/releases/latest/download/install.ps1?check=$nonce" -OutFile $installer -UseBasicParsing -ErrorAction Stop
    & $installer -AgentKey $agentKey
    if (-not $?) { throw 'Zeude installer failed.' }
} finally {
    Remove-Item $installer -ErrorAction SilentlyContinue
    $agentKey = $null
    $secureKey = $null
}
```

실행 정책 오류가 나면 `Set-ExecutionPolicy -Scope Process RemoteSigned` 후 재시도합니다. 회사 관리 정책으로 차단되면 `#ai-native`에 문의합니다.

설치기는 Node.js 18+와 실제 `claude` 경로를 확인하고, `SHA256SUMS`로 `zeude-shim.mjs`를 검증한 뒤 구버전 `.exe` shim을 정리하고 `claude.cmd`·`zeude.cmd`·`Zeude Paseo.cmd`(기존 Codex가 있으면 `codex.cmd` 포함)를 설치합니다. 체크섬 불일치는 우회하지 않습니다. 다운로드 주소나 endpoint를 임의로 덮어쓰지 않습니다.

## 검증과 로그인

터미널과 Paseo를 닫고 새 PowerShell을 열어 확인합니다.

```powershell
Get-Command claude | Select-Object Source
Get-Command zeude | Select-Object Source
zeude doctor
if ($LASTEXITCODE -ne 0) { throw 'Zeude doctor failed.' }
claude --version
```

- `claude`가 `$env:USERPROFILE\.zeude\bin\claude.cmd`로, `zeude`가 `$env:USERPROFILE\.zeude\bin\zeude.cmd`로 해석되어야 합니다. 다른 경로면 PATH 우선순위를 확인합니다.
- `credentials`, `bin\zeude-shim.mjs`, `bin\claude.cmd`, `bin\zeude.cmd`가 실제로 존재하는지 확인합니다.
- Claude를 새로 실행한 후 `$env:USERPROFILE\.claude\skills`와 `$env:USERPROFILE\.codex\skills`에 회사 공통 스킬이 내려왔는지 확인합니다. 설치기 자체는 스킬 파일을 복사하지 않으므로 바이너리 설치만으로 동기화 완료라고 보고하지 않습니다.
- 스킬이 내려오지 않으면 doctor 결과와 실행 경로를 확인하고 `#ai-native`에 문의합니다. WSL 재설치를 기본 해결책으로 안내하지 않습니다.
- 위 OTT 요청을 다시 수행하고 `Start-Process ('https://zeude.vercel.app/auth?ott=' + [Uri]::EscapeDataString($ott.token))`으로 대시보드를 엽니다. 키·OTT를 로그나 응답에 출력하지 않습니다.

**완료 기준:** doctor 성공, `.cmd` shim 경로·`zeude-shim.mjs`·credentials·OTT 인증 확인, 양쪽 회사 스킬 동기화 확인, 대시보드 열기. Windows 실기 검증 없이 설치 완료라고 하지 않습니다.

VSCode 확장은 shim을 거치지 않을 수 있습니다. CLI 설치 성공만으로 확장 모니터링까지 완료라고 판단하지 말고 새 확장 세션의 대시보드 수신을 별도로 확인합니다.

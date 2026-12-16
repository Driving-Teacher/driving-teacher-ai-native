# AI Native 온보딩 운영자 Runbook

> **이 문서는 공개 레포용 일반 운영 가이드입니다.**
> 어드민 URL, GCP/서버 접속 정보, API 키 발급 화면, 노션 페이지/DB ID, 담당자 실명·연락처 같은 비공개 정보는 이 문서에 적지 않고 **사내 노션 핸드오프 페이지**에서만 관리합니다.

신규 입사자 온보딩은 셀프 페이싱([`SETUP.md`](../SETUP.md) → `/ai-onboarding` + `/onboarding`)으로 돌아갑니다.
운영자(담당자)가 직접 강의를 열 필요는 없고, **① AI가 대신 못 해주는 권한·키 발급**, **② `#ai-native` 막힘 대응**, **③ 진척 확인·인프라/스킬 유지보수** 세 가지만 챙기면 됩니다.

---

## 1. 전체 구조 한눈에 보기

```text
노션 「🤖 AI Native」 페이지 (진입점)
  └─▶ SETUP.md (입사 첫날 설치 · Step 0~7, Mac / Windows 네이티브 PowerShell)
        └─▶ /ai-onboarding Step 1 (게이트 · 20~25분)
              ├─▶ /onboarding      (회사·팀·문화 · Day 1~9 · 하루 30분)
              └─▶ /ai-onboarding   (도구·스킬·Zeude 회고·선언 · Step 2~10 · 본인 속도)
```

- **Windows는 WSL 없이 설치 가능**합니다 (`SETUP.md` + [`docs/zeude-windows-setup.md`](./zeude-windows-setup.md)).
- **Paseo 데스크톱 앱**(`https://paseo.sh/download`)은 **Zeude 연결 직전**에 설치해 한 번 열었다 닫도록 안내합니다. 이후 OS별 Zeude 연결(`Mac: install.sh / /zeude-setup`, `Windows: install.ps1`)을 실행하면 Windows에서도 `~/.paseo/config.json`이 한 번에 자동 연동됩니다.
- 두 트랙은 사내 노션의 **개인별 트래커(`온보딩 진행 · {이름}`)**, **온보딩 진행 현황 DB**, **온보딩 질문 로그 DB**를 함께 읽고 씁니다.
- 상세 설계 근거: [`docs/superpowers/specs/2026-07-28-onboarding-track-split-design.md`](./superpowers/specs/2026-07-28-onboarding-track-split-design.md)

---

## 2. 사람이 직접 발급해줘야 하는 항목

### A. 입사 첫날 요청 3종 (`SETUP.md` Step 1-3)

신규 입사자가 `#ai-native`에 아래 요청을 남기면 순서대로 처리합니다.

| 항목 | 운영자 액션 | 주의사항 |
|---|---|---|
| **1) 회사 CLIProxy 키 (`sk-...`)** | `sk-`로 시작하는 프록시 접속 키를 **개인 DM**으로 전달 | 별도 VPN/Tailscale 설치 불필요(키만으로 HTTPS 접속). 공개 채널·노션·커밋·스크린샷에 키 노출 금지 |
| **2) Zeude 초대 링크** | 이 레포 폴더에서 Claude Code `/zeude-invite` 또는 Codex `$zeude-invite` 실행(인원수 `1`, 팀명 기본값) 후 링크 전달 | **링크는 1시간 만료.** 만료·분실 시 재발급 |
| **3) GitHub 초대** | 입사자의 GitHub username을 `Driving-Teacher` org 및 비공개 `driving-teacher-knowledge-base` 레포에 초대 | 초대 메일 수락 전에는 `/company-setup`에서 403 발생 |

> **노션 권한 확인**: 입사자가 사내 노션 워크스페이스와 온보딩 페이지·트래커 DB에 접근 가능한지 함께 확인합니다. (권한이 없으면 `/ai-onboarding`·`/onboarding`이 진척을 저장하지 못합니다.)
>
> *(참고: Hermes 봇 만들기는 온보딩 커리큘럼에서 제외되었습니다. 별도 API 키·Slack App 권한 발급은 필요하지 않습니다.)*

---

## 3. CLIProxy 운영 참고 (두 가지 레이어)

회사 공용 CLIProxy는 두 레이어로 나뉩니다:

| 레이어 | 무엇 | 운영자 역할 |
|---|---|---|
| **접속 키 (`sk-...`)** | 누가 프록시를 호출할 수 있는가 | 신규 입사자 첫날 DM 전달. 클라이언트 연결은 `SETUP.md` Step 4 또는 `/cliproxy-connect` 스킬(Claude Code · Codex · Aside 일괄 연결)로 처리 |
| **계정 풀 (OAuth 등록)** | 실제 quota를 제공하는 팀 계정 풀 | 계정 추가·목록·제거·상태 점검은 Zeude managed 스킬 **`/cliproxy`**(`list` / `add claude` / `add codex` / `remove` / `test`)로 관리 |

- 새 모델 출시 직후 `"version X or newer is required"` 같은 400 오류가 전체적으로 발생하면 프록시 바이너리 업데이트 시점입니다 (세부 절차는 사내 노션 핸드오프 참고).

---

## 4. `#ai-native` 자주 오는 막힘 빠른 대응표

상세 트러블슈팅은 [`SETUP.md#안-될-때`](../SETUP.md#안-될-때)와 [`docs/zeude-windows-setup.md`](./zeude-windows-setup.md)를 기준으로 안내합니다.

| 증상 | 가장 흔한 원인 | 바로 안내할 해결책 |
|---|---|---|
| `/zeude-setup`이 안 뜸 | `cd`로 레포 폴더에 안 들어간 상태에서 실행 | `/exit` → 레포 폴더로 `cd` → `claude`(또는 Codex는 `$zeude-setup`) 재실행 |
| `/ai-onboarding`·`/onboarding`이 안 뜸 | `/zeude-setup` 미완료 또는 스킬 sync 전 | `/zeude-setup` 완료 확인 → 새 터미널에서 `claude --version` 실행 (Windows는 `Get-Command claude` + `zeude doctor`) |
| Claude 응답 없음 / 개인 로그인 화면 뜸 | CLIProxy 키 오입력 또는 환경변수 미적용 | `SETUP.md` Step 4 환경변수·키 확인 → 터미널(및 Paseo) **완전 종료 후 재실행** |
| Paseo에서만 Zeude 기록이 안 보임 | `/zeude-setup` 전부터 Paseo가 켜져 있었거나 Windows에서 Paseo 설치 후 `install.ps1` 미재실행 | Paseo **완전 종료 후 재시작** → 짧은 질문 후 `/zeude` 대시보드 수신 확인 (Windows는 `Get-Command claude -All` 첫 결과가 `.zeude\bin\claude.cmd`인지 확인하고, Paseo를 나중에 깔았다면 `docs/zeude-windows-setup.md`의 `install.ps1` 1회 재실행) |
| Zeude 초대 링크 만료 / `zd_` 키 분실 | 링크 1시간 경과 또는 브라우저 창 닫음 | 운영자가 `/zeude-invite`(또는 `$zeude-invite`)로 새 링크 재발급 |
| `/company-setup`에서 403 에러 | 비공개 KB 레포 권한 미부여 또는 GitHub 초대 미수락 | GitHub org·KB 레포 초대 확인 → 입사자 메일함에서 초대 수락 |
| 노션 진척이 저장/조회 안 됨 | `/mcp`에서 개인 계정으로 인증했거나 노션 페이지 권한 없음 | Claude Code는 `/mcp` → `claude.ai Notion` 재인증(**회사 계정**으로), Codex는 `codex mcp add notion --url https://mcp.notion.com/mcp` + 노션 접근 권한 확인 |
| Aside에서 회사 스킬이 안 보임 | Aside에 Zeude 스킬 폴더 미연결 | `/cliproxy-connect aside` 실행 후 Aside 새 세션 열기 |

---

## 5. 진척 확인 & 유지보수

### 주 1회 가벼운 체크
- **노션 온보딩 진행 현황 DB**: 입사자별 `AI Step`(0~10) · `진행 Day`(1~9) 확인. 며칠째 Step 1~2에서 멈춰 있으면 DM으로 가볍게 15분 체크인 제안
- **노션 온보딩 질문 로그 DB**: `못 찾음❌`으로 기록된 질문은 회사 KB·노션 빈칸이므로 주기적으로 보강
- **Zeude 대시보드 (`/zeude`)**: 사용량 집계 및 스킬 동기화 정상 여부 확인

### 자료·스킬을 고쳐야 할 때 (어디를 수정하나?)

| 대상 | 수정 위치 | 반영 방식 |
|---|---|---|
| **회사 공통 스킬** (`ai-onboarding`, `onboarding`, `company-setup`, `cliproxy`, `cliproxy-connect` 등) | **Zeude 대시보드 > Skills 탭** (전원 admin) | 저장하면 다음 sync 때 전 직원(`~/.claude/skills/` · `~/.codex/skills/`) 자동 반영 |
| **KB 데이터 전용 스킬** (`kb`) | 비공개 `driving-teacher-knowledge-base` 레포 `.claude/skills/` | PR 머지 후 `git pull` |
| **설치 가이드 · 인프라 스킬 · 발표 덱** | 이 레포 (`SETUP.md`, `.claude/commands/`, `.codex/skills/`, `docs/deck/ai-native.md`) | PR 머지. 덱 수정 시 아래 빌드 필수 |

**발표 덱 수정 시 빌드 명령:**
```bash
python3 scripts/build-deck.py          # docs/deck/ai-native.md → .html 빌드
python3 scripts/build-deck.py --check  # 최신 여부 검증
```
> `.html` 파일은 자동 생성 결과물이므로 직접 수정하지 않습니다.

---

## 6. 담당자 교체 / 부재 시 인수인계 체크리스트

휴직·휴가·롤 변경으로 담당자를 넘길 때 아래 순서로 인계합니다.

- [ ] **사내 노션 핸드오프 페이지 갱신**: 부재 기간, 임시 담당자, 비공개 어드민/서버 접근 정보, 현재 진행 중인 입사자 현황 정리
- [ ] **권한 4종 실제 동작 확인** (인계 미팅 20~30분, 화면 공유로 직접 1회 실행):
  - [ ] CLIProxy 키(`sk-...`) 확인·발급 및 `/cliproxy list` 동작 확인
  - [ ] `/zeude-invite`(또는 `$zeude-invite`) 1회 실행 테스트 (Zeude admin 권한 확인)
  - [ ] GitHub `Driving-Teacher` org 및 비공개 KB 레포 초대 권한 확인
  - [ ] 노션 온보딩 페이지 · 진행 현황 DB · 질문 로그 DB 편집/공유 권한 확인
- [ ] **Zeude 대시보드 > Skills 탭 점검**: `ai-onboarding` · `onboarding` · `cliproxy-connect` 등에 이전 담당자 이름이 박혀 있으면 일반화 또는 임시 담당자로 갱신
- [ ] *(선택)* 서버/어드민 권한 이관이 번거로운 경우 CLIProxy 예비 키를 사전 확보해 안전한 채널(1Password 등)로 전달
- [ ] **`#ai-native` 공지 고정**: 부재 기간과 임시 담당자 멘션을 채널에 공지하고 핀 고정

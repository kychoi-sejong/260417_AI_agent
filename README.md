# 노코드 AI 에이전트 개발 실습 — 환경 설정 가이드

> **강의**: 국가데이터처 실무자를 위한 AI 101 — 4/17(금) 실습
> **참고 채널**: [citizendev9c 유튜브](https://www.youtube.com/@citizendev9c)

---

## n8n 이용 방법 선택

n8n을 사용하는 방법은 크게 두 가지:

| 방식 | 장점 | 단점 |
|------|------|------|
| **클라우드** (n8n.io) | 설치 불필요, Google 연동 간편 | 14일 무료 체험 후 유료 |
| **로컬 호스팅** | 무료 | 초기 설정 과정 필요 |

이 가이드는 **로컬 호스팅** 방식을 기준으로 설명

---

## n8n 로컬 설치

### Node.js 설치

[https://nodejs.org/ko/download](https://nodejs.org/ko/download) 에서 운영체제에 맞는 설치 파일을 다운로드

### n8n 설치

```bash
npm install n8n -g
```

### n8n 실행 확인

```bash
n8n start
```

설치가 완료되면 브라우저에서 [http://localhost:5678](http://localhost:5678) 에 접속해 계정을 생성하고 워크플로우 시작 가능

> **주의**: 로컬 환경에서는 외부에서 접근할 수 없어 Webhook이 동작하지 않음. 아래 Cloudflare Tunnel 설정이 필요.

---

## Cloudflare Tunnel 설정 (Webhook용)

> 참고 영상: [https://www.youtube.com/watch?v=DhuaKAW819s](https://www.youtube.com/watch?v=DhuaKAW819s)

### cloudflared 설치

**macOS**
```bash
brew install cloudflared
```

**Windows**
```powershell
winget install --id Cloudflare.cloudflared
```

### 터널 실행

```bash
cloudflared tunnel --url http://localhost:5678
```

실행하면 `https://xxxx-xxxx.trycloudflare.com` 형식의 임시 URL 생성

### 환경 변수 설정

생성된 URL을 n8n의 Webhook URL로 등록 필요. 추가로 아래 두 환경 변수도 함께 설정.

```bash
export WEBHOOK_URL="https://xxxx-xxxx.trycloudflare.com"
export N8N_ENFORCE_SETTINGS_FILE_PERMISSIONS="false"
export GENERIC_TIMEZONE="Asia/Seoul"
```

> **불편한 점**: cloudflared를 재실행할 때마다 URL이 바뀌므로 환경 변수를 매번 수동으로 수정해야 함. 이를 자동화하는 스크립트를 아래에서 제공.

---

## n8n 실행 스크립트 사용법

터널 실행 → URL 추출 → 환경 변수 업데이트 → n8n 시작을 **한 번에** 처리하는 스크립트.

### macOS / Linux — `n8n-tunnel.sh`

```bash
# 실행 권한 부여 (최초 1회)
chmod +x n8n-tunnel.sh

# 실행
./n8n-tunnel.sh
```

스크립트가 자동으로:
1. 기존 cloudflared 종료
2. 새 터널 실행 및 URL 추출
3. `~/.zshrc`의 `WEBHOOK_URL` 업데이트
4. n8n 시작

### Windows — `n8n-tunnel.ps1`

PowerShell에서 실행함.

```powershell
# 실행 정책 허용 (최초 1회, 관리자 PowerShell에서)
Set-ExecutionPolicy -ExecutionPolicy RemoteSigned -Scope CurrentUser

# 실행
.\n8n-tunnel.ps1
```

스크립트가 자동으로:
1. 기존 cloudflared 종료
2. 새 터널 실행 및 URL 추출
3. 시스템 사용자 환경 변수 `WEBHOOK_URL` 영구 업데이트
4. n8n 시작

---

## Google Vertex AI 연결 설정

n8n의 AI 노드에서 무료 크레딧을 제공하는 **Google Vertex AI**를 LLM으로 사용함.

> **Vertex AI 무료 크레딧**: 카드 등록 후 90일간 $300 크레딧 제공
> **Google Cloud Console**: [https://console.cloud.google.com](https://console.cloud.google.com)

### Google Cloud 프로젝트 생성

> **중요**: 프로젝트 생성 시 '위치(Location)' 항목에서 반드시 **[조직 없음 / No organization]** 을 선택할 것.
> 조직이 있는 프로젝트에서는 서비스 계정 키 생성이 조직 정책으로 차단될 수 있음.

### 서비스 계정 생성

1. Google Cloud Console에서 **IAM 및 관리자 > 서비스 계정** 으로 이동
2. **서비스 계정 만들기** 클릭
3. 서비스 계정 ID 입력 (예: `n8n-vertex-ai`)
   - 영문 소문자, 숫자, 하이픈(-) 사용 권장
   - 입력 후 이메일이 자동 생성됨: `n8n-vertex-ai@프로젝트-ID.iam.gserviceaccount.com`
4. **[만들고 계속하기]** 클릭

### 역할(권한) 부여

역할 선택 화면에서 **Vertex AI 사용자 (Vertex AI User)** 를 검색하여 선택함.

> 보안을 위해 `Vertex AI User` 권한만 부여하는 것을 권장함.
> Google Cloud의 다른 리소스도 제어하려면 `편집자(Editor)` 권한을 부여해도 됨.

### JSON 키 파일 발급

1. 생성된 서비스 계정 클릭 → **키(Keys)** 탭 선택
2. **키 추가 > 새 키 만들기** → **JSON** 형식 선택 → **만들기**
3. `.json` 파일이 자동으로 다운로드됨

키 파일 형식 예시(`key-example.json` 참고):

```json
{
  "type": "service_account",
  "project_id": "프로젝트-ID",
  "private_key_id": "프라이빗-키-ID",
  "private_key": "-----BEGIN PRIVATE KEY-----\n...\n-----END PRIVATE KEY-----\n",
  "client_email": "n8n-vertex-ai@프로젝트-ID.iam.gserviceaccount.com",
  ...
}
```

### n8n에 Vertex AI Credential 등록

1. n8n에서 **Credentials > Add Credential > Google Vertex AI** 선택
2. 다운로드한 `.json` 파일을 텍스트 편집기(메모장, VS Code 등)로 열기
3. `{` 부터 `}` 까지 **전체 내용**을 복사하여 붙여넣기

> **주의사항**:
> - `client_email` 값이 실제 서비스 계정 이메일과 정확히 일치하는지 확인할 것
> - `private_key` 항목에 `\n` 같은 줄바꿈 기호가 포함되어 있어야 정상 — 수동 수정 금지
> - 조직 정책으로 프로젝트를 새로 만들었다면, 이전 프로젝트의 이메일을 사용하지 않도록 주의

---

## n8n 워크플로우 생성

기본 AI 채팅 에이전트 워크플로우 구성:

1. **Chat Trigger** 노드 추가: `When chat message received`
2. **AI Agent** 노드 추가: Add Node → AI → AI Agent
3. AI Agent 노드의 **Model** 설정에서 앞서 등록한 Vertex AI Credential 연결

> 참고 영상: [https://www.youtube.com/watch?v=VlsgHC5xkPA](https://www.youtube.com/watch?v=VlsgHC5xkPA)

---

## 파일 목록

| 파일 | 설명 |
|------|------|
| `n8n-tunnel.sh` | macOS/Linux용 n8n 실행 스크립트 (터널 + 환경변수 자동 설정) |
| `n8n-tunnel.ps1` | Windows용 n8n 실행 스크립트 (터널 + 환경변수 자동 설정) |
| `key-example.json` | Google Cloud 서비스 계정 JSON 키 파일 형식 예시 |

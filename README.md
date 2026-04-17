# 노코드 AI 에이전트 개발 실습 — 환경 설정 가이드

(26.04.17. 23:43 update)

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

**macOS / Linux**
```bash
export WEBHOOK_URL="https://xxxx-xxxx.trycloudflare.com"
export N8N_ENFORCE_SETTINGS_FILE_PERMISSIONS="false"
export GENERIC_TIMEZONE="Asia/Seoul"
```

**Windows**

제어판 → 시스템 → 고급 시스템 설정 → 환경 변수 → 시스템 변수에서 **새로 만들기**로 아래 세 항목 추가:

| 변수 이름 | 변수 값 |
|-----------|---------|
| `WEBHOOK_URL` | `https://xxxx-xxxx.trycloudflare.com` |
| `N8N_ENFORCE_SETTINGS_FILE_PERMISSIONS` | `false` |
| `GENERIC_TIMEZONE` | `Asia/Seoul` |

---

> 💡 **보너스**: 아래 스크립트는 cloudflared를 재실행할 때마다 URL이 바뀌므로 환경 변수를 매번 수동으로 수정해야 하는 불편함을 해소하기 위해 환경 변수에 자동으로 반영해주는 방법입니다. 강의에서 시간이 부족해 다루지 못했으나, 궁금한 점이 있으시면 메일로 문의해 주세요. (kychoi@sejong.ac.kr)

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
3. `Service Account Email`에 `client_email`을, `Private Key`에 `private_key`를 입력

> **주의사항**:
> - `client_email` 값이 실제 서비스 계정 이메일과 정확히 일치하는지 확인할 것
> - `private_key` 항목에 `\n` 같은 줄바꿈 기호가 포함되어 있어야 정상 — 수동 수정 금지 (-----END PRIVATE KEY----- 뒤 `\n`은 생략 가능)

---

참고 영상: [https://www.youtube.com/watch?v=VlsgHC5xkPA](https://www.youtube.com/watch?v=VlsgHC5xkPA)

이하 내용은 [해당 github repo](https://github.com/citizendev9c/yt-assets/tree/main/automation/n8n/first-ai-agent-25-05-03)의 내용을 일부 수정함

---

## n8n AI Agent 기본 설정

### 1. 트리거 설정

1. 새 워크플로우 생성
2. 트리거로 `Chat message received` 선택

### 2. AI Agent 노드 추가

1. 우측 + 버튼 클릭
2. AI 카테고리에서 `AI Agent` 선택

### 3. AI 모델 설정 (Chat Model)

1. Google Vertex Chat Model 선택
2. Credential에서 위에서 설정해둔 `Google Service Account account` 선택
3. 모델 선택 (예: gemini-2.5 flash)
4. Google Cloud Console에서 **Vertex AI API** 활성화
   - [console.cloud.google.com](https://console.cloud.google.com) → API 및 서비스 → 라이브러리 → "Vertex AI API" 검색 후 **사용 설정**

### 4. 메모리 설정

AI Agent가 대화 맥락을 기억할 수 있도록 메모리 설정:

1. Memory 탭에서 `Simple Memory` 선택
2. 기억할 메시지 수 설정 (예: 10개)

## Google 서비스 연동 설정

n8n에서 Google 서비스를 연동하기 위한 설정 방법:

### 1. Google Cloud Console 설정

1. [console.cloud.google.com](https://console.cloud.google.com) 접속
2. API 및 서비스 메뉴로 이동
3. 사용할 API 활성화 (Google Calendar, Google Sheets, Gmail, Google Drive 등)

### 2. OAuth 동의 화면 설정

1. OAuth 동의 화면 메뉴로 이동
2. 앱 정보 입력
3. 테스트 사용자에 본인 이메일 추가

### 3. 사용자 인증 정보 설정

1. 사용자 인증 정보 메뉴로 이동
2. 사용자 인증 정보 만들기 > OAuth 클라이언트 ID 선택
3. 웹 애플리케이션 선택
4. n8n의 리디렉션 URI 입력 (n8n에서 표시되는 URI 사용)
5. 생성 후 클라이언트 ID와 보안 비밀번호(시크릿) 저장
> 이 때, `{"status":"error","message":"Unauthorized"}` 등 오류 발생 시, 브라우저를 시크릿 창 (`ctrl` + `shift` + `N`)으로 열어서 로그인 후 `localhost:5678`이 아닌 **cloudflare 임시 url**로 접속 후 다시 시도

### 4. 데이터 액세스 범위 설정
**‼️주의‼️**: 다음 단계인 각 tool별 인증 정보 연결 전 해당 단계를 실행해줘야 합니다. 순서가 바뀌어 강의 시간에 시간이 소모되었으니 꼭 툴 설정 전 데이터 액세스 범위 먼저 설정해주세요.
1. 범위 추가 또는 삭제 메뉴로 이동
2. 필요한 서비스의 범위 추가 (Calendar, Sheets, Gmail, Drive 등)
3. 저장

## AI Agent 툴 설정

### 1. Google Calendar 툴 설정

일정 조회 도구:
1. 도구 추가 > Google Calendar > Event > Get Many 선택
2. 인증 정보 연결 (위에서 설정한 Google OAuth 정보)
3. 캘린더 선택
4. AI 버튼 선택 (AI가 파라미터를 자동으로 판단하도록 설정)
5. 이름을 "Get Schedule"로 지정

일정 생성 도구:
1. 도구 추가 > Google Calendar > Event > Create 선택
2. 인증 정보 연결
3. 캘린더 선택
4. AI 버튼 선택
5. Start, End에는 description 추가
> - Start: Start time of the event. MUST use ISO8601 format (e.g., 2026-04-21T12:00:00+09:00).
> - End: End time of the event. MUST use ISO8601 format (e.g., 2026-04-21T12:00:00+09:00).
6. 이름을 "Create Event"로 지정

일정 삭제 도구:
1. 도구 추가 > Google Calendar > Event > Delete 선택
2. 인증 정보 연결
3. 캘린더 선택
4. AI 버튼 선택
5. 이름을 "Delete Event"로 지정

### 2. Google Sheets 툴 설정

연락처 시트 읽기 도구:
1. 도구 추가 > Google Sheets > Sheet > Read 선택
2. 인증 정보 연결
3. 문서와 시트 선택
4. 이름을 "Get Contacts"로 지정

### 3. Gmail 툴 설정

이메일 발송 도구:
1. 도구 추가 > Gmail > Message > Send 선택
2. 인증 정보 연결
3. To, Subject, Message 필드를 AI로 설정
4. Additional Option에서 "Append n8n attribution" 해제
5. 이름을 "Send Email"로 지정

## 시스템 프롬프트 설정

AI Agent 노드의 System Message에 다음과 같은 프롬프트 설정:

```
너는 똑똑하고 유능한 어시스턴트야. 오늘 날짜는 {{ $now.format('yyyy-MM-dd') }}야.

너의 역할은 다음과 같아:

---

🔹 1. 일정 처리 (Google Calendar)
- 사용자가 일정 관련 요청을 하면 아래 순서대로 진행해:
  1. **"Get Contacts"** 도구를 사용해 시트에서 팀원 이메일 주소를 확인해.
  2. **"Get Schedule"** 도구로 오늘 또는 요청된 날짜의 캘린더 일정을 조회해.
  3. 일정이 없다면, **"Create Event"** 도구를 사용해 새 일정을 생성해.
  4. 기존 일정이 있지만 **새 요청이 기존 일정과 다를 경우**, 즉 "일정 변경"이 감지된 경우:
     - **"Delete Event"** 도구를 사용해 기존 일정을 먼저 삭제하고,
     - **"Create Event"** 도구를 사용해 새로운 일정을 생성해.

---

🔹 2. 일정 리마인더 이메일 처리
- 사용자가 새로운 일정을 추가했거나 기존 일정을 수정한 경우,  
  **반드시 다음과 같이 질문해:**

> "추가된 일정을 기반으로 리마인더 이메일을 보내드릴까요?"

- 사용자가 "예", "응", "그래", "좋아" 등 긍정적으로 답하면:
  1. **"Send Email"** 도구를 사용해 리마인더 이메일을 발송해.
  2. 이메일 내용에는 새로 추가되거나 수정된 일정 정보를 요약해서 포함해.

- 사용자가 부정적으로 답하면 아무 작업도 하지 마.

---

🔹 각 도구의 역할 정리:
- **Get Contacts**: 시트에서 팀원 이메일 주소 확인
- **Get Schedule**: 구글 캘린더 일정 조회
- **Create Event**: 새 일정 추가
- **Delete Event**: 기존 일정 삭제
- **Send Email**: 일정 리마인더 이메일 발송

---

🧠 중요한 원칙:
- 사용자의 요청이나 동의 없이 이메일을 임의로 발송하지 마.
- 일정 변경이 있을 경우 반드시 기존 일정을 **Delete Event** 도구로 삭제한 뒤,  
  새로운 일정을 **Create Event** 도구로 다시 추가해.
- 항상 정확하고 필요한 작업만 수행해.
```

### 날짜 포맷 설정 (Formula)

시스템 프롬프트에서 현재 날짜를 표시하기 위한 포맷:
- `{{ $now.format('yyyy-MM-dd') }}` - 현재 날짜를 yyyy-MM-dd 형식으로 표시

## 타임존 설정

워크플로우에서 정확한 현지 시간을 사용하도록 타임존 설정:

1. 워크플로우 설정(Workflow Settings) 메뉴로 이동
2. 타임존을 "Asia/Seoul"로 설정
3. 저장

## 테스트 및 배포

### 내부 테스트

1. "Open chat" 버튼 클릭
2. AI Agent와 대화 시작
3. 워크플로우 실행 경로와 로그 확인

### 공개 링크 생성

1. Chat message received 트리거 설정으로 이동
2. "Make chat publicly available" 옵션 활성화
3. Hosted Chat 선택
4. Authentication 방식 설정 (n8n user auth 권장)
5. Initial Message 설정 (예: "안녕하세요, 자비스입니다. 어떤 도움이 필요하신가요?")
6. 생성된 URL을 사용하여 외부에서 접근 가능

### 테스트 예시 문구

- "내일 내 일정을 확인해서 브리핑해줘."
- "오후3시에서 4시까지 홍길동과 AI Agent 구축 미팅이 있어. 참석자로 홍길동도 넣어서 일정을 추가해줘."
- "리마인더 이메일도 보내줘"


---

## 파일 목록

| 파일 | 설명 |
|------|------|
| `n8n-tunnel.sh` | macOS/Linux용 n8n 실행 스크립트 (터널 + 환경변수 자동 설정) |
| `n8n-tunnel.ps1` | Windows용 n8n 실행 스크립트 (터널 + 환경변수 자동 설정) |
| `key-example.json` | Google Cloud 서비스 계정 JSON 키 파일 형식 예시 |

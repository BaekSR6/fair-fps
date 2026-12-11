# React + Vite

This template provides a minimal setup to get React working in Vite with HMR and some ESLint rules.

Currently, two official plugins are available:

- [@vitejs/plugin-react](https://github.com/vitejs/vite-plugin-react/blob/main/packages/plugin-react) uses [Oxc](https://oxc.rs)
- [@vitejs/plugin-react-swc](https://github.com/vitejs/vite-plugin-react/blob/main/packages/plugin-react-swc) uses [SWC](https://swc.rs/)

## React Compiler

The React Compiler is not enabled on this template because of its impact on dev & build performances. To add it, see [this documentation](https://react.dev/learn/react-compiler/installation).

## Expanding the ESLint configuration

If you are developing a production application, we recommend using TypeScript with type-aware lint rules enabled. Check out the [TS template](https://github.com/vitejs/vite/tree/main/packages/create-vite/template-react-ts) for information on how to integrate TypeScript and [`typescript-eslint`](https://typescript-eslint.io) in your project.

# FairFPS Admin Dashboard

FairFPS 게임 서버의 플레이어 정보, 보안 이벤트 및 치트 탐지 현황을 관리하기 위한 관리자 웹 애플리케이션입니다.

## 1. 기술 스택

| 기술 | 용도 |
|---|---|
| React | 관리자 UI |
| Vite | 개발 서버 및 빌드 |
| Axios | REST API 통신 |
| Recharts | 보안 통계 시각화 |
| Lucide React | UI 아이콘 |
| FastAPI | 관리자 REST API |
| SQLite | 플레이어 및 보안 데이터 저장 |

## 2. 개발 환경

- Node.js (설치된 Vite 버전의 요구사항 충족 필요)
- npm
- Python
- Git

버전 확인:

```powershell
node -v
npm -v
python --version
```

## 3. 프런트엔드 설치

프로젝트 최상위 디렉터리에서 실행합니다.

```powershell
cd admin
npm ci
```

필요한 라이브러리는 `package.json`과 `package-lock.json`을 기반으로 설치됩니다.

## 4. 관리자 API 서버 실행

별도의 터미널에서 프로젝트 최상위 디렉터리를 기준으로 실행합니다.

```powershell
cd server
python -m pip install -r requirements.txt
```

관리자 API Key 생성 및 등록:

```powershell
$env:FAIR_FPS_ADMIN_KEY = (python -c "import secrets; print(secrets.token_urlsafe(32))")
```

API Key 확인:

```powershell
echo $env:FAIR_FPS_ADMIN_KEY
```

FastAPI 서버 실행:

```powershell
cd server
python -m uvicorn admin_api:app --reload --host 127.0.0.1 --port 8000
```

## 5. 프런트엔드 실행

별도의 터미널에서 실행합니다.

```powershell
cd admin
npm run dev
```

브라우저 접속 주소:

- 관리자 페이지: http://127.0.0.1:5173
- 관리자 API: http://127.0.0.1:8000
- Swagger API 문서: http://127.0.0.1:8000/docs

## 6. API 프록시 설정

Vite 개발 서버는 `/api`로 시작하는 HTTP 요청을 FastAPI 서버로 전달합니다.

| 항목 | 설정 |
|---|---|
| 프런트엔드 호스트 | 127.0.0.1 |
| 프런트엔드 포트 | 5173 |
| API 서버 호스트 | 127.0.0.1 |
| API 서버 포트 | 8000 |
| 프록시 경로 | /api |

관련 설정 파일: `vite.config.js`

## 7. 관리자 API

| Method | Endpoint | 설명 |
|---|---|---|
| GET | / | API 서버 상태 확인 |
| GET | /api/admin/players | 플레이어 목록 조회 |
| POST | /api/admin/players/{session_id}/unban | 플레이어 밴 해제 |
| GET | /api/admin/events | 보안 이벤트 조회 |
| GET | /api/admin/stats | 보안 통계 조회 |

관리자 기능을 호출할 때는 HTTP 요청 헤더에 `X-Admin-Key`를 포함해야 합니다.

## 8. 보안 및 주의사항

- 관리자 API Key를 소스 코드에 하드코딩하지 않습니다.
- 관리자 API Key를 GitHub에 업로드하지 않습니다.
- 각 개발자는 자신의 로컬 관리자 API Key를 생성합니다.
- 실제 세션 정보가 포함된 데이터베이스를 GitHub에 업로드하지 않습니다.
- 관리자 API 서버는 기본적으로 로컬 환경에서만 실행합니다.
- 밴 해제 기능은 기존 세션 정보를 유지하며 세션 밴 상태만 초기화합니다.
- 현재 프록시 설정은 로컬 개발 환경을 대상으로 합니다.
# Claude CLI를 WSL에서 로그인할 때 브라우저가 안 열리는 경우 대응 가이드

이 문서는 **Windows 호스트 + WSL Ubuntu** 환경에서 `claude auth login` 실행 시
윈도우 브라우저가 자동으로 안 열리거나, 잘못된 OAuth URL을 열어서
**authentication code** 화면만 보이는 문제를 정리합니다.

> 검증 환경: Claude Code `2.1.73`, WSL Ubuntu, 2026-03-12

---

## 0) 문제 요약

WSL에서 `claude auth login`을 실행하면 다음 2가지 현상이 섞여 보일 수 있습니다.

1. 브라우저가 자동으로 전혀 안 열림
2. 터미널에 출력된 URL을 직접 열었더니 로그인 후 **authentication code** 화면만 나옴

이때 핵심 포인트는 아래와 같습니다.

- **터미널에 출력된 fallback URL이 항상 정답은 아니다**
- 실제로는 Claude CLI가 내부적으로 **`localhost:<port>/callback`** 기반 URL을 열려고 시도할 수 있다
- 이 **실제 자동 로그인 URL**을 열어야 성공 확률이 높다

---

## 1) 왜 authentication code 화면이 뜨는가

관찰된 동작 기준으로, `claude auth login`은 다음 두 종류의 흐름을 사용할 수 있습니다.

### A. 수동 코드 입력 쪽으로 이어질 수 있는 URL

예시 특징:

- `redirect_uri=https://platform.claude.com/oauth/code/callback`

이 URL을 직접 열면, 브라우저에서 **authentication code** 문자열만 보이는 흐름으로 갈 수 있습니다.

### B. 자동 로컬 콜백 로그인 URL

예시 특징:

- `redirect_uri=http://localhost:<포트>/callback`

이 URL은 Claude CLI가 로컬에서 띄운 임시 포트로 다시 돌아오는 방식입니다.
이 흐름이 잡히면 CLI가 자동으로 토큰 교환을 이어서 처리할 수 있습니다.

**즉, WSL 환경에서는 `localhost:<포트>/callback` 이 들어간 URL을 열어야 합니다.**

---

## 2) 실제 자동 로그인 URL을 기록하도록 `xdg-open` 래퍼 만들기

WSL에서는 Claude CLI가 `xdg-open`으로 브라우저를 열려고 시도할 수 있습니다.
이때 어떤 URL을 실제로 열려고 했는지 로그로 남기면 문제를 안정적으로 해결할 수 있습니다.

### 2-1. 래퍼 설치

```bash
mkdir -p ~/.local/bin ~/.claude

cat > ~/.local/bin/xdg-open <<'EOF2'
#!/usr/bin/env bash
set -euo pipefail
printf '%s | %s\n' "$(date -Is)" "$*" >> "$HOME/.claude/xdg-open.log"
if [ "$#" -lt 1 ]; then
  echo 'Usage: xdg-open <target>' >&2
  exit 1
fi
target="$1"
exec /mnt/c/WINDOWS/System32/WindowsPowerShell/v1.0/powershell.exe -NoProfile -Command "Start-Process \"$target\"" >/dev/null 2>&1
EOF2

chmod +x ~/.local/bin/xdg-open
```

### 2-2. `~/.local/bin`이 PATH 앞쪽에 있는지 확인

```bash
echo "$PATH"
command -v xdg-open
```

기대 결과:

- `command -v xdg-open` → `~/.local/bin/xdg-open`

> 브라우저 자동 오픈은 여전히 실패할 수 있습니다. 중요한 건 **자동 오픈 성공 여부가 아니라, 실제 URL이 `~/.claude/xdg-open.log`에 남는 것**입니다.

---

## 3) 로그인 절차

### 3-1. 로그인 시작

```bash
claude auth login
```

### 3-2. Claude CLI가 실제로 열려고 한 URL 확인

```bash
tail -n 1 ~/.claude/xdg-open.log
```

출력 예시:

```text
2026-03-12T20:36:26+09:00 | https://claude.ai/oauth/authorize?...&redirect_uri=http%3A%2F%2Flocalhost%3A38795%2Fcallback&...
```

### 3-3. 반드시 아래 조건을 만족하는 URL만 복사해서 **윈도우 브라우저 주소창**에 직접 열기

필수 조건:

- `redirect_uri=http://localhost:<포트>/callback` 포함
- `code_challenge=...` 포함
- `state=...` 포함

이 URL을 그대로 브라우저에 열고 로그인/승인을 진행합니다.

---

## 4) 성공 여부 확인

승인 후 CLI 상태 확인:

```bash
claude auth status
```

정상 예시:

```json
{
  "loggedIn": true,
  "authMethod": "claude.ai",
  "apiProvider": "firstParty"
}
```

---

## 5) 브라우저에 authentication code 화면이 떴다면

대부분 아래 상황입니다.

- 잘못된 URL을 열었음
- 즉, `platform.claude.com/oauth/code/callback` 흐름을 직접 열었을 가능성이 높음

이 경우 다시 아래 순서로 진행합니다.

1. 현재 로그인 시도를 취소
2. `claude auth login`
3. `tail -n 1 ~/.claude/xdg-open.log`
4. 새로 기록된 URL 중 `localhost:<포트>/callback` 이 들어간 URL을 브라우저에서 직접 열기

---

## 6) 빠른 체크리스트

### 로그인 시작

```bash
claude auth login
```

### 실제 로그인 URL 확인

```bash
tail -n 1 ~/.claude/xdg-open.log
```

### 성공 확인

```bash
claude auth status
```

### 로그아웃

```bash
claude auth logout
```

---

## 7) 이번에 실제로 성공했던 패턴

실제 검증에서는 아래 패턴으로 해결되었습니다.

1. `claude auth login` 실행
2. 브라우저 자동 오픈은 실패
3. `~/.claude/xdg-open.log`에서 실제 URL 확인
4. 그 URL은 `redirect_uri=http://localhost:38795/callback` 형태였음
5. 그 URL을 윈도우 브라우저에서 직접 열어 승인
6. `claude auth status`가 `loggedIn: true`를 반환

---

## 8) 핵심 한 줄 요약

WSL에서 Claude CLI 로그인이 꼬이면,
**터미널에 찍힌 URL보다 `~/.claude/xdg-open.log`에 기록된 `localhost:<포트>/callback` URL을 우선 신뢰**하세요.

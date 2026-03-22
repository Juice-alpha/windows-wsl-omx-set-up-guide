# Windows -> WSL -> VS Code -> Git/SSH -> Node -> Codex -> OMX 빠른 셋업 가이드 (KR)

이 문서는 기존 `README.md`의 전체 설치 가이드를 보완하는 **빠른 실행용 한국어 체크리스트**입니다.

> 대상: Windows에서 WSL Ubuntu 개발 환경을 처음 잡고, VS Code + Node + Codex + OMX까지 한 번에 올리고 싶은 경우

---

## 0) VS Code 시스템 인스톨러 설치

Windows에서 먼저 VS Code를 **system installer**로 설치합니다.

- 다운로드: https://code.visualstudio.com/thank-you?dv=win64

설치 후에는 Windows에서 VS Code를 한 번 실행해 두세요.

---

## 1) WSL 설치

### PowerShell (관리자)

```powershell
wsl --install
```

- 설치가 끝나면 **재부팅**합니다.
- 재부팅 후 Ubuntu 창이 자동으로 뜨면 그대로 진행합니다.
- 자동으로 안 뜨면 **시작 메뉴에서 `Ubuntu` 검색 후 실행**합니다.

초기 Ubuntu 계정 생성 예시:

```text
Create a default Unix user account: <your-username>
New password:
Retype new password:
passwd: password updated successfully
```

완료되면 아래처럼 WSL 셸 프롬프트가 보입니다.

```text
username@computer-name:~$
```

---

## 2) Ubuntu 기본 패키지 설치 + zsh 기본 셸 변경

### WSL Ubuntu shell

```bash
sudo apt update && sudo apt upgrade -y
sudo apt install -y git curl zsh build-essential
chsh -s $(which zsh)
```

- 패스워드를 묻는 경우 Ubuntu 계정 비밀번호를 입력합니다.
- `chsh` 적용 후에는 **터미널을 다시 열거나 WSL 세션을 다시 시작**하는 편이 확실합니다.

### 확인 포인트

- VS Code 실행
- `WSL: Connect to WSL` 또는 WSL 터미널로 진입
- 기본 셸이 `zsh`로 바뀌었는지 확인

```bash
echo $SHELL
```

정상이면 보통 `/usr/bin/zsh`가 출력됩니다.

---

## 3) Git / SSH 설정 (생략 가능)

### WSL Ubuntu shell

Git 사용자 정보 설정:

```bash
git config --global user.name "너이름"
git config --global user.email "이메일"
```

SSH 키 생성:

```bash
ssh-keygen -t ed25519 -C "이메일"
```

- 보통은 `Enter` `Enter` `Enter`로 진행하면 됩니다.

공개키 출력:

```bash
cat ~/.ssh/id_ed25519.pub
```

출력된 키를 복사해서 GitHub에 등록합니다.

- GitHub -> `Settings` -> `SSH and GPG keys` -> `New SSH key`

등록 테스트:

```bash
ssh -T git@github.com
```

성공하면 아래와 비슷한 메시지가 뜹니다.

```text
Hi <username>! You've successfully authenticated, but GitHub does not provide shell access.
```

안 되면 키 등록/권한/복사 누락 여부부터 다시 확인하세요.

---

## 4) Node 설치

먼저 `nvm`을 설치합니다.

### WSL Ubuntu shell

```bash
curl -o- https://raw.githubusercontent.com/nvm-sh/nvm/v0.39.7/install.sh | bash
```

터미널을 다시 열거나 셸 설정을 다시 불러옵니다.

```bash
source ~/.bashrc
```

Node LTS 설치:

```bash
nvm install --lts
nvm use --lts
```

버전 확인:

```bash
node -v
npm -v
```

---

## 5) Codex / OMX 설치

### WSL Ubuntu shell

```bash
npm install -g @openai/codex
npm install -g oh-my-codex
```

필요하면 Codex 로그인:

```bash
codex login
```

OMX 초기 설정 및 점검:

```bash
omx setup
omx doctor
```

버전 확인:

```bash
codex --version
omx --version
```

---

## 6) 한 번에 점검할 체크리스트

### PowerShell (사용자)

```powershell
wsl --status
wsl -l -v
```

### WSL Ubuntu shell

```bash
echo $SHELL
git --version
node -v
npm -v
codex --version
omx --version
```

정상 기준:

- WSL Ubuntu가 실행된다.
- 기본 셸이 `zsh`다.
- Git / Node / npm / Codex / OMX 명령이 모두 잡힌다.
- GitHub SSH 테스트가 성공한다.

---

## 7) 메모

- 가능하면 프로젝트는 `/mnt/c/...`보다 **WSL 내부 경로**(예: `~/code/...`)에 두는 편이 안정적입니다.
- Codex/OMX도 Windows PowerShell보다 **WSL Ubuntu 안에서 설치/실행**하는 쪽이 덜 헷갈립니다.
- 더 자세한 전체 설명은 루트 `README.md`를 참고하세요.

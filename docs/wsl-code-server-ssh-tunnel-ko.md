# Windows + WSL 환경에서 code-server/OMX 안전 접속 설정 가이드 (상세)

이 문서는 **Windows 호스트 + WSL Ubuntu(원격)** 환경에 `code-server`를 올리고,
**SSH 키 인증 + SSH 터널**로만 접속하도록 구성하는 절차를 정리합니다.

> 목표: 외부로 `code-server` 포트를 직접 노출하지 않고, SSH를 통한 안전한 접속만 허용

---

## 0) 구성 개요

- **원격 서버**: Windows + WSL Ubuntu (여기서 code-server 실행)
- **접속 클라이언트(로컬)**: 노트북/데스크톱/모바일
- **접속 경로**:
  1. 클라이언트 → Windows IP:`2222` (SSH)
  2. Windows portproxy → WSL:`22`
  3. SSH LocalForward `8080 -> 127.0.0.1:8080`
  4. 브라우저 `http://127.0.0.1:8080`

---

## 1) 원격 WSL(Ubuntu) 기본 설치

### 1-1. 필수 패키지 + SSH 서버 + code-server 설치

```bash
sudo apt update
sudo apt install -y curl openssh-server

# SSH 서버 시작/자동시작
sudo systemctl enable --now ssh

# code-server 설치
curl -fsSL https://code-server.dev/install.sh | sh
```

### 1-2. code-server 사용자 서비스 실행

```bash
systemctl --user enable --now code-server
systemctl --user is-active code-server
```

`active`가 나오면 정상입니다.

---

## 2) code-server 로컬 바인딩 + 비밀번호

`code-server`는 반드시 로컬 루프백으로만 바인딩합니다.

```bash
mkdir -p ~/.config/code-server

# 강한 비밀번호 생성(예시)
NEWPASS="$(openssl rand -base64 24 | tr -d '\n')"

cat > ~/.config/code-server/config.yaml <<EOF2
bind-addr: 127.0.0.1:8080
auth: password
password: ${NEWPASS}
cert: false
EOF2

chmod 600 ~/.config/code-server/config.yaml
systemctl --user restart code-server

echo "code-server password: $NEWPASS"
```

> 비밀번호는 안전한 위치(비밀 관리자 등)에 저장하고, 저장소에 커밋하지 마세요.

---

## 3) Windows에서 WSL SSH 포트 중계(관리자 CMD)

WSL의 `172.x.x.x` 주소는 다른 장치에서 직접 접근이 어려울 수 있으므로,
Windows LAN IP의 `2222`를 WSL `22`로 포워딩합니다.

먼저 `ipconfig`로 Windows의 Wi-Fi/Ethernet IPv4를 확인하세요 (예: `192.168.0.25`).

### 3-1. 관리자 CMD 실행

- 시작 메뉴에서 `cmd` 검색
- **명령 프롬프트 → 관리자 권한으로 실행**

### 3-2. portproxy + 방화벽 규칙

```cmd
for /f "delims=" %i in ('wsl -e sh -lc "hostname -I | awk \"{print $1}\""') do set WSLIP=%i

netsh interface portproxy delete v4tov4 listenaddress=0.0.0.0 listenport=2222
netsh interface portproxy delete v4tov4 listenaddress=<REMOTE_WINDOWS_LAN_IP> listenport=2222
netsh interface portproxy add v4tov4 listenaddress=<REMOTE_WINDOWS_LAN_IP> listenport=2222 connectaddress=%WSLIP% connectport=22

netsh advfirewall firewall add rule name="WSL SSH 2222" dir=in action=allow protocol=TCP localport=2222

sc stop iphlpsvc
sc start iphlpsvc

netsh interface portproxy show all
netstat -ano | findstr :2222
```

`<REMOTE_WINDOWS_LAN_IP>`는 실제 IPv4(예: `192.168.0.25`)로 바꿔 실행하세요.

`LISTENING`이 보이면 정상입니다.

---

## 4) 클라이언트(로컬)에서 SSH 키 등록

> 아래는 접속하는 쪽(로컬) 터미널에서 실행합니다.

```bash
# 키 생성(없으면)
ssh-keygen -t ed25519 -a 100 -C "my-laptop"

# 원격 공개키 등록 (Windows LAN IP 사용)
ssh-copy-id -p 2222 <WSL_USER>@<REMOTE_WINDOWS_LAN_IP>

# 키 인증 확인
ssh -p 2222 -o PreferredAuthentications=publickey -o PasswordAuthentication=no <WSL_USER>@<REMOTE_WINDOWS_LAN_IP> "echo KEY_OK"
```

`KEY_OK`가 출력되면 키 인증 준비 완료입니다.

---

## 5) 원격 WSL에서 SSH 비밀번호 로그인 차단(권장)

키 로그인 확인 후 적용하세요.

```bash
printf '%s\n' \
'PubkeyAuthentication yes' \
'PasswordAuthentication no' \
'KbdInteractiveAuthentication no' \
'PermitRootLogin no' \
| sudo tee /etc/ssh/sshd_config.d/99-key-only.conf >/dev/null

sudo sshd -t && sudo systemctl restart ssh
```

검증:

```bash
sudo sshd -T | grep -E 'pubkeyauthentication|passwordauthentication|kbdinteractiveauthentication|permitrootlogin'
```

---

## 6) 접속(일상 사용)

로컬에서 SSH 터널 실행:

```bash
ssh -N -p 2222 -L 8080:127.0.0.1:8080 <WSL_USER>@<REMOTE_WINDOWS_LAN_IP>
```

브라우저 접속:

- `http://127.0.0.1:8080`
- `config.yaml`의 `password` 입력

> `ssh -N ...`를 실행한 터미널(터널 창)을 닫으면 접속이 끊깁니다.

---

## 7) 편의 설정(~/.ssh/config)

로컬 `~/.ssh/config` 예시:

```sshconfig
Host my-code
  HostName <REMOTE_WINDOWS_LAN_IP>
  User <WSL_USER>
  Port 2222
  LocalForward 8080 127.0.0.1:8080
  ServerAliveInterval 5
  ExitOnForwardFailure yes
```

이후:

```bash
ssh -N my-code
```

---

## 8) 외부 네트워크(집 밖) 접속: Tailscale 권장

공인 IP 포트 개방 대신 Tailscale 사용을 권장합니다.

1. 원격 PC와 클라이언트(노트북/폰)에 Tailscale 설치/로그인
2. 원격 노드의 Tailscale IP(보통 `100.x.y.z`) 확인
3. 터널 대상 주소를 LAN IP 대신 Tailscale IP로 변경

```bash
ssh -N -p 2222 -L 8080:127.0.0.1:8080 <WSL_USER>@<TAILSCALE_IP>
```

---

## 9) 문제 해결

### A. `ssh ... 172.20.x.x` timeout

- WSL 내부 IP는 타 장치에서 직접 접근이 안 될 수 있습니다.
- Windows LAN IP + portproxy(2222)를 사용하세요.

### B. `Permission denied (publickey)`

- 서버가 키 인증만 허용 중인데, 해당 클라이언트에 개인키가 없을 때 발생합니다.
- 키 생성/등록(`ssh-copy-id`)을 해당 클라이언트에서 다시 수행하세요.

### C. `2222` 포트가 안 열림

- 관리자 CMD에서 아래 재확인:

```cmd
netsh interface portproxy show all
netstat -ano | findstr :2222
```

- 필요 시 `iphlpsvc` 재시작:

```cmd
sc stop iphlpsvc
sc start iphlpsvc
```

### D. Avast/백신이 PowerShell 명령 차단

- 휴리스틱 오탐(명령줄 탐지)일 수 있습니다.
- 관리자 **CMD** 기반 `netsh` 명령으로 진행하면 우회 가능.

### E. WSL 재시작 후 접속 불가

- WSL IP가 바뀌어 portproxy 대상이 달라졌을 수 있습니다.
- 3번 절차(`WSLIP` 재조회 + portproxy 재등록)를 다시 실행하세요.

### F. code-server 터미널에서 `omx`/`codex` 명령이 안 잡힘

- 원인: `code-server` systemd user 서비스 환경의 `PATH`에 nvm 경로가 없을 수 있음
- 해결:

```bash
NODE_BIN_DIR="$(dirname "$(command -v node)")"
mkdir -p ~/.config/systemd/user/code-server.service.d
cat > ~/.config/systemd/user/code-server.service.d/10-path.conf <<EOF2
[Service]
Environment=PATH=${NODE_BIN_DIR}:/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin:/usr/games:/usr/local/games:/snap/bin
EOF2

systemctl --user daemon-reload
systemctl --user restart code-server
```

---

## 10) 공개 전 개인정보/보안 체크리스트

문서/이슈/커밋 업로드 전에 반드시 확인:

- [ ] 실사용 IP/LAN 주소를 플레이스홀더로 대체 (`<REMOTE_WINDOWS_LAN_IP>`)
- [ ] 사용자명/호스트명/조직명 마스킹
- [ ] `~/.config/code-server/config.yaml`의 `password` 값 미포함
- [ ] SSH private key(`id_ed25519`) 절대 업로드 금지
- [ ] 인증 토큰/API 키/세션 쿠키 미포함
- [ ] 접속 로그/스크린샷의 민감 정보(경로, 계정명) 가림 처리

---

## 11) 빠른 점검 명령 모음

### 원격 WSL

```bash
systemctl is-active ssh
systemctl --user is-active code-server
ss -ltnp | grep -E ':22\s|:8080\s'
```

### Windows 관리자 CMD

```cmd
netsh interface portproxy show all
netstat -ano | findstr :2222
```

### 로컬

```bash
ssh -p 2222 -o PreferredAuthentications=publickey -o PasswordAuthentication=no <WSL_USER>@<REMOTE_WINDOWS_LAN_IP> "echo FINAL_OK"
```

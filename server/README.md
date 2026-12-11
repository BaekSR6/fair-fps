# FairFPS servers

For the full step-by-step gameplay, attack, ban, database, and LAN checklist, see [TEST_MANUAL.md](TEST_MANUAL.md).

Both game servers use WebSocket and share the same game rules and JSON messages. Their validation policies differ:

| Server | Transport | Address | Validation |
| --- | --- | --- | --- |
| `weak_server.py` | WebSocket | `ws://127.0.0.1:7779/ws` | Deliberately accepts altered movement, ammo, damage, reload, and pickup values |
| `secure_server.py` | WebSocket | `ws://127.0.0.1:7778/ws` | Checks movement, ammo, fire interval, reload, and pickup requests; rejects tampering and logs `[CHEAT DETECTED]` |

Both use 100 HP, 25 damage per hit, 12 rounds, 0.2-second fire interval, 1.5-second reload, 3-second respawn, a 3-minute match, and the same item spawn rules. Valid play should behave the same on both.

Clients send `move_input` messages with `dx`, `dy`, and `rotation`; the servers compute player positions using server time and the shared movement speed. The secure server rejects oversized input vectors and ignores client coordinates. The weak server trusts the vector magnitude and still accepts legacy client-supplied coordinates, so altered inputs can demonstrate speed and teleport cheats.

Invisible perimeter colliders and server bounds keep normal movement inside the map. Weak mode still accepts direct coordinates, so a forged position can bypass interior walls while remaining within the map boundary.

The secure server allows a 100 px coin pickup distance to match Godot's pickup collision area and movement update delay. A distance rejection is logged as `[PICKUP REJECTED]` and does not count toward the three-strike disconnect rule.

Match lifecycle is `waiting → playing → finished/resetting → waiting`. A three-strike violation or an active player's disconnect sends one `match_end` result to connected clients, then closes both sockets. A new round starts only after the previous clients have disconnected; it resets scores, violations, ammo/reload/fire timers, coins, projectiles, and the match timer. Connections arriving during result delivery are rejected with `room_restarting` and can reconnect.

## Install and start

Run from the project root:

```powershell
cd C:\fair-fps\fair-fps
python -m pip install -r server\requirements.txt
python server\secure_server.py
```

Replace the last line with `python server\weak_server.py` to run the vulnerable mode. In Godot, open the project and select a name and server from the startup lobby.

The secure server creates and opens `server\fairfps.sqlite3` automatically, so Python game-server logging does not require Docker or a separate database service. The file persists across server restarts. Set `FAIR_FPS_DATABASE_PATH` to choose a different SQLite file.

Godot first shows a lobby where the player can choose a display name and server. The name can be changed on a later connection. Secure mode issues an opaque session token on the first join and Godot saves it in `user://fairfps_identity.cfg`; reconnects present that token. SQLite stores only the token's SHA-256 hash. The associated session ID is the persistent ban identity, so changing the display name does not clear a ban. Three violations ban that session; the server records the session ID, timestamp, source IP, and reason in `player_sessions` and `security_events` and rejects the token on reconnect. The database file is `server\fairfps.sqlite3` by default.

This is a session ban, not account authentication: a player who deletes local data can request another session. The database also supports administrator-managed IP restrictions through `ip_bans`; IP bans are not automatic because multiple people may share one public/LAN IP. To restrict an address manually, open the SQLite file with a SQLite client and run:

```powershell
INSERT INTO ip_bans (ip_address, reason) VALUES ('192.168.0.25', 'administrator restriction') ON CONFLICT (ip_address) DO UPDATE SET reason = excluded.reason, banned_at = CURRENT_TIMESTAMP;
```

View recent secure-server events and ban records from the project root with Python's built-in SQLite module:

```powershell
python -c "import sqlite3; c=sqlite3.connect('server/fairfps.sqlite3'); [print(r) for r in c.execute('SELECT occurred_at, player_id, ip_address, event_type, detail FROM security_events ORDER BY id DESC LIMIT 100')]"
python -c "import sqlite3; c=sqlite3.connect('server/fairfps.sqlite3'); [print(r) for r in c.execute('SELECT occurred_at, player_id, detail FROM security_events WHERE event_type=? ORDER BY id DESC LIMIT 20', ('match_end',))]"
python -c "import sqlite3; c=sqlite3.connect('server/fairfps.sqlite3'); [print(r) for r in c.execute('SELECT session_id, display_name, last_ip, banned_at, ban_reason FROM player_sessions WHERE banned_at IS NOT NULL')]"
python -c "import sqlite3; c=sqlite3.connect('server/fairfps.sqlite3'); [print(r) for r in c.execute('SELECT ip_address, banned_at, reason FROM ip_bans ORDER BY banned_at DESC')]"
```

The Python game servers bind to `0.0.0.0` by default. The Godot client uses `127.0.0.1`; for another PC on the same LAN, uncomment the `host = "192.168.0.10"` line in `script/network_manager.gd` and replace the example with the server PC's LAN IPv4 address. Keep the selected server mode's port: secure Python is TCP port `7778`; weak Python is `7779`. Allow the matching inbound TCP port in Windows Firewall on the server PC. In elevated PowerShell, for example:

```powershell
New-NetFirewallRule -DisplayName "FairFPS Secure Python WebSocket" -Direction Inbound -Protocol TCP -LocalPort 7778 -Action Allow -Profile Private
```

Use port `7779` and a different rule name when testing the weak server. Configure Python bind address and ports with `FAIR_FPS_HOST` (default `0.0.0.0`), `FAIR_FPS_SECURE_WS_PORT` (default `7778`), and `FAIR_FPS_WEAK_WS_PORT` (default `7779`). The Spring backend is separate, uses PostgreSQL, and does not serve the Godot game. It uses `127.0.0.1:7780` in secure mode and `127.0.0.1:7777` in vulnerable mode. Internet connections from outside the LAN also require router port forwarding and an appropriate public deployment setup.

Both servers move bullets at 700 px/s and apply damage when a bullet reaches a player's collision rectangle. Bullets stop at the map walls or expire at their range limit. The weak server also retains its older `move`, `shoot`, `reload`, and `state` aliases.

## 관리자 API 서버 실행 방법

### 1. 라이브러리 설치

```powershell
cd server
python -m pip install -r requirements.txt
```

### 2. 관리자 API Key 생성 및 등록

```powershell
$env:FAIR_FPS_ADMIN_KEY = (python -c "import secrets; print(secrets.token_urlsafe(32))")
```

생성된 관리자 키 확인:

```powershell
echo $env:FAIR_FPS_ADMIN_KEY
```

### 3. 관리자 API 서버 실행

```powershell
python -m uvicorn admin_api:app --reload --host 127.0.0.1 --port 8000
```
### 3.1 계속하기 귀찮다면 
```powershell
[System.Environment]::SetEnvironmentVariable(
    "FAIR_FPS_ADMIN_KEY",
    $env:FAIR_FPS_ADMIN_KEY,
    "User"
)
```

### 4. 관리자 API 테스트

- Swagger: http://127.0.0.1:8000/docs
- Authorize 버튼을 클릭하고 생성한 API Key를 입력한다.

### 주의사항

- API Key를 소스 코드에 직접 작성하지 않는다.
- API Key를 GitHub에 업로드하지 않는다.
- PowerShell을 종료하면 해당 터미널에 설정한 환경변수가 사라진다.
- 관리자 API 서버는 기본적으로 로컬 환경에서만 실행한다.

## 치트 공격 및 방어 테스트

FairFPS는 서버 측 보안 검증의 효과를 확인하기 위해 두 가지 공격 테스트 방식을 제공합니다.

- **Python 기반 테스트:** 서버에 비정상적인 요청을 직접 전송하여 보안 검증 기능을 테스트합니다.
- **Godot 기반 테스트:** 게임 클라이언트 내부의 치트 테스트 UI를 통해 실제 플레이 환경에서 공격 및 방어 과정을 시연합니다.(편의성을 추가하였습니다, 다만 선택권이 없어졌습니다)

### Godot 다중 인스턴스 설정

Godot 에디터의 `Debug > Customize Run Instances` 메뉴에서 다중 인스턴스 실행을 활성화하고 인스턴스 수를 2개로 설정합니다.

| 인스턴스     | 실행 인자                  | 역할          |
| -------- | ---------------------- | ----------- |
| Player 1 | `-- --profile=player1` | 정상 플레이어     |
| Player 2 | `-- --profile=player2` | 치트 테스트 플레이어 |

Player 2에서는 F1 키를 통해 치트 테스트 UI를 사용할 수 있습니다.

### 지원하는 치트 테스트

- Infinite HP: 체력 조작
- Infinite Ammo: 탄약 조작
- Infinite Cash: 재화 조작
- Speed Hack: 이동 속도 조작
- Rapid Fire: 발사 속도 조작
- Teleport: 좌표 조작

### 테스트 대상 서버

| 서버            | 포트   | 목적             |
| ------------- | ---- | -------------- |
| Weak Server   | 7779 | 보안 취약점 재현      |
| Secure Server | 7778 | 비정상 요청 탐지 및 차단 |

동일한 치트 기능을 각 서버에서 실행하여 보안 검증 적용 여부에 따른 동작 차이를 확인할 수 있습니다.

### 주의사항

치트 테스트 기능은 교육 및 보안 검증을 목적으로 구현되었습니다.

치트 UI는 디버그 빌드의 Player 2 프로필에서 사용하도록 제한됩니다. 이러한 클라이언트 측 제한은 보안 수단이 아니며, 실제 치트 방어는 서버 측 검증 로직에서 수행합니다.


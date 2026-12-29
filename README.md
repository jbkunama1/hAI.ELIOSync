# hAI.ELIOSync

[![Build](https://github.com/jbkunama1/hAI.ELIOSync/actions/workflows/build.yml/badge.svg)](https://github.com/jbkunama1/hAI.ELIOSync/actions/workflows/build.yml) ![GHCR](https://img.shields.io/badge/ghcr.io-hai.eliosync-blue?logo=docker) ![Port](https://img.shields.io/badge/Port-8111-green) ![Netz](https://img.shields.io/badge/Netz-highfishNetwork-orange) ![Upstream](https://img.shields.io/badge/Upstream-localtonet%2Felio-lightgrey?logo=github) ![Arch](https://img.shields.io/badge/arch-amd64%20%7C%20arm64-informational)

🔄 Täglicher Upstream-Check · 🩺 Healthcheck `/healthz` · 🔒 nur verschlüsselte Daten

Eigener Sync-Server für das Terminal [Elio](https://github.com/localtonet/elio#running-your-own-sync-server), als GHCR-Image für Portainer.

## Ablauf

- GitHub Actions baut das Image `ghcr.io/jbkunama1/hai.eliosync:latest` aus dem Upstream-Repo `localtonet/elio`.
- Täglich um 03:17 UTC prüft der Workflow, ob es auf `localtonet/elio` einen neuen Commit gibt. Nur dann baut er neu und merkt sich den Stand in `.upstream-sha`.
- Manuell: Actions → „Build und Upstream-Check“ → Run workflow (mit „Immer bauen“ erzwingt man den Build).

## Deploy in Portainer

1. Datenordner anlegen, der Container läuft als Benutzer `app` (UID 1654):
   ```bash
   mkdir -p /opt/hai-eliosync/data && chown 1654:1654 /opt/hai-eliosync/data
   ```
2. Netzwerk `highfishNetwork` muss existieren (`docker network create highfishNetwork`).
3. Portainer → Stacks → Add stack → Repository oder Web-Editor mit `docker-compose.yml`.
4. Umgebungsvariablen aus `stack.env.example` eintragen. Pflicht ist nur `SYNC_PUBLIC_URL`.
5. Deploy. Erreichbar unter `http://<host>:8111`, Health: `/healthz`.

### ⚡ Kurzfassung in Portainer

1. **Registry:** Settings → Registries → Add registry → GitHub (ghcr.io), Benutzer und Token mit `read:packages` eintragen. Entfällt, wenn das Paket öffentlich ist.
2. **Host vorbereiten:** `mkdir -p /opt/hai-eliosync/data && chown 1654:1654 /opt/hai-eliosync/data` und, falls nötig, `docker network create highfishNetwork`.
3. **Stack anlegen:** Stacks → Add stack → Name `hai-eliosync`.
4. **Compose einfügen:** Web editor → Inhalt von `docker-compose.yml` hineinkopieren.
5. **Variablen setzen:** Environment variables → Advanced mode → Inhalt von `stack.env.example` einfügen und mindestens `SYNC_PUBLIC_URL` anpassen.
6. **Deploy:** Deploy the stack klicken.
7. **Prüfen:** Unter Containers muss `hai-eliosync` nach etwa 30 Sekunden `healthy` zeigen. Test: `curl http://<host>:8111/healthz` liefert `"ok"`.
8. **Elio verbinden:** In Elio → Sync die Adresse aus `SYNC_PUBLIC_URL` eintragen.
9. **Update:** Nach einem neuen Build Stack öffnen → Update the stack → Re-pull image and redeploy.

### 🛠️ Fehler: `SQLite Error 14: unable to open database file`

Der Container (Benutzer `app`, UID 1654) darf nicht in `/opt/hai-eliosync/data` schreiben. Das Image startet kurz als root, setzt die Rechte auf `/data` bei jedem Start selbst und startet den Server dann als `app`. Bei älteren Stacks hilft einmalig:

```bash
chown -R 1654:1654 /opt/hai-eliosync/data
```

## 🖥️ Nutzung in Elio

1. Elio öffnen → **Sync** (Seitenleiste oder Befehlspalette `Ctrl+Shift+P`).
2. Als Server-Adresse den Wert aus `SYNC_PUBLIC_URL` eintragen.
3. Erstes Gerät: **This is my first device** → Passwort mit mindestens 10 Zeichen wählen. Den Recovery-Key sicher aufbewahren, er wird nur einmal angezeigt.
4. Weitere Geräte: **I already sync on another device** → Sync-Code vom ersten Gerät (**Add another device**) eingeben.
5. Optional: Mit Localtonet anmelden, dann entfällt der Sync-Code.

Der Server speichert nur verschlüsselte Daten. Das Passwort und der Schlüssel verlassen die Geräte nicht.

## Umgebungsvariablen

Alle Werte werden in Portainer als Umgebungsvariablen gesetzt. Ist eine Variable leer oder fehlt sie, gilt der Standardwert. Werte ohne Anführungszeichen eintragen.

| Variable | Standardwert | Im Container | Bedeutung |
|---|---|---|---|
| `SYNC_PUBLIC_URL` | – (Pflicht) | `Sync__PublicUrl` | Öffentliche HTTPS-Adresse, die Elio nutzt. Localtonet-Nachweise gelten nur für genau diese Adresse |
| `HOST_PORT` | `8111` | – | Port auf dem Host, im Container immer 8080 |
| `SYNC_LOCALTONET` | `https://localtonet.com` | `Sync__Localtonet` | Prüfstelle für Localtonet-Anmeldung. Leer = Localtonet-Anmeldung aus |
| `SYNC_STATIC_TOKENS` | leer | `Sync__StaticTokens` | Feste Zugänge `token=konto;token2=konto2`. Geheimnis, nur in Portainer eintragen |
| `SYNC_MAX_BYTES` | `4194304` (4 MB) | `Sync__MaxBytes` | Speicher pro Konto |
| `SYNC_MAX_VAULTS` | `100000` | `Sync__MaxVaults` | Höchstzahl gespeicherter Datenspeicher insgesamt |
| `SYNC_VAULT_IDLE_DAYS` | `0` | `Sync__VaultIdleDays` | Ungenutzte Speicher nach so vielen Tagen löschen. `0` = nie |
| `SYNC_BEHIND_PROXY` | `true` | `Sync__BehindProxy` | `true`, wenn ein Reverse Proxy oder Tunnel `X-Forwarded-For` mitschickt |
| `SYNC_TRUSTED_PROXIES` | leer | `Sync__TrustedProxies` | Adressen oder Netze des Proxys, mit Komma getrennt, z. B. `172.18.0.0/16`. Leer = jedem wird geglaubt |
| `SYNC_ACCOUNTS_WITHOUT_SIGNIN` | `true` | `Sync__AccountsWithoutSignIn` | Sync-Codes ohne Konto erlauben. `false` führt bei Sync-Codes zu Fehler 401 |
| `SYNC_NEW_ACCOUNTS_PER_DAY` | `10` | `Sync__NewAccountsPerDay` | Neue Speicher pro Adresse und Tag per Sync-Code |
| `SYNC_SHARE_RELAY` | `true` | `Sync__ShareRelay` | Geteilte Terminals weiterleiten (WebSocket `/v1/share/...`) |
| `SYNC_SHARE_WITHOUT_ACCOUNT` | `true` | `Sync__ShareWithoutAccount` | Terminals auch ohne Konto teilen |
| `SYNC_SHARE_ROOMS_PER_ACCOUNT` | `4` | `Sync__ShareRoomsPerAccount` | Gleichzeitig geteilte Terminals pro Konto |
| `SYNC_SHARE_VIEWERS_PER_ROOM` | `16` | `Sync__ShareViewersPerRoom` | Zuschauer pro geteiltem Terminal |
| `SYNC_MCP_RELAY` | `true` | `Sync__McpRelay` | KI-Werkzeuge weiterleiten (WebSocket `/v1/mcp/host`, POST `/mcp/...`) |
| `SYNC_MCP_DEVICES_PER_ADDRESS` | `16` | `Sync__McpDevicesPerAddress` | Geräte pro Adresse für KI-Werkzeuge |
| `SYNC_MCP_REQUESTS_PER_MINUTE` | `120` | `Sync__McpRequestsPerMinute` | Anfragen pro Gerät und Minute |
| `SYNC_MCP_BYTES_PER_MINUTE` | `16777216` (16 MB) | `Sync__McpBytesPerMinute` | Datenmenge pro Gerät und Minute |
| `LOG_LEVEL` | `Information` | `Logging__LogLevel__Default` | Allgemeines Log-Level |
| `LOG_LEVEL_ASPNETCORE` | `Warning` | `Logging__LogLevel__Microsoft.AspNetCore` | Log-Level für Anfragen wie `/healthz`. `Information` zur Fehlersuche |

Fest im Image: `Sync__Database=/data/sync.db` und `Urls=http://+:8080`.

## Reverse Proxy

Der Container spricht nur HTTP. Davor gehört ein Proxy mit HTTPS, der WebSocket-Upgrades weiterleitet, Puffern für `/v1/share/`, `/v1/mcp/` und `/mcp/` abschaltet, ein Read-Timeout über 30 s hat und `/mcp/`-Adressen nicht ins Access-Log schreibt.

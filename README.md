# hAI.ELIOSync

[![Build](https://github.com/jbkunama1/hAI.ELIOSync/actions/workflows/build.yml/badge.svg)](https://github.com/jbkunama1/hAI.ELIOSync/actions/workflows/build.yml) ![GHCR](https://img.shields.io/badge/ghcr.io-hai.eliosync-blue?logo=docker) ![Port](https://img.shields.io/badge/Port-8111-green) ![Netz](https://img.shields.io/badge/Netz-highfishNetwork-orange) ![Upstream](https://img.shields.io/badge/Upstream-localtonet%2Felio-lightgrey?logo=github)

🔄 Täglicher Upstream-Check · 🩺 Healthcheck `/healthz` · 🔒 nur verschlüsselte Daten

Eigener Sync-Server für das Terminal [Elio](https://github.com/localtonet/elio#running-your-own-sync-server), als GHCR-Image für Portainer auf portainer10.

## Ablauf

- GitHub Actions baut das Image `ghcr.io/jbkunama1/hai.eliosync:latest` aus dem Upstream-Repo `localtonet/elio`.
- Täglich um 03:17 UTC prüft der Workflow, ob es auf `localtonet/elio` einen neuen Commit gibt. Nur dann baut er neu und merkt sich den Stand in `.upstream-sha`.
- Manuell: Actions → „Build und Upstream-Check“ → Run workflow (mit „Immer bauen“ erzwingt man den Build).

## Deploy auf portainer10

1. Datenordner anlegen, der Container läuft als Benutzer `app` (UID 1654):
   ```bash
   mkdir -p /opt/hai-eliosync/data && chown 1654:1654 /opt/hai-eliosync/data
   ```
2. Netzwerk `highfishNetwork` muss existieren (`docker network create highfishNetwork`).
3. Portainer → Stacks → Add stack → Repository oder Web-Editor mit `docker-compose.yml`.
4. Umgebungsvariablen aus `stack.env.example` eintragen. Pflicht ist nur `SYNC_PUBLIC_URL`.
5. Deploy. Erreichbar unter `http://<portainer10>:8111`, Health: `/healthz`.

## Umgebungsvariablen

| Variable | Bedeutung |
|---|---|
| `SYNC_PUBLIC_URL` | Pflicht. Öffentliche HTTPS-Adresse, die die Clients nutzen |
| `HOST_PORT` | Port auf dem Host, Standard 8111 |
| `SYNC_LOCALTONET` | Prüfstelle für Localtonet-Anmeldung; leer = aus |
| `SYNC_STATIC_TOKENS` | `token=konto;token2=konto2` für Betrieb ohne Localtonet (Geheimnis, nur in Portainer) |
| `SYNC_BEHIND_PROXY` | `true`, wenn ein Reverse Proxy davor sitzt |
| `SYNC_TRUSTED_PROXIES` | IP/Netz des Proxys, z. B. `172.16.0.0/12` |
| `SYNC_MAX_BYTES`, `SYNC_MAX_VAULTS`, `SYNC_VAULT_IDLE_DAYS` | Speichergrenzen |
| `SYNC_ACCOUNTS_WITHOUT_SIGNIN`, `SYNC_NEW_ACCOUNTS_PER_DAY` | Sync-Codes ohne Konto |
| `SYNC_SHARE_*` | Geteilte Terminals (WebSocket `/v1/share/...`) |
| `SYNC_MCP_*` | Relay für KI-Werkzeuge (WebSocket `/v1/mcp/host`, POST `/mcp/...`) |

## Reverse Proxy

Der Container spricht nur HTTP. Davor gehört ein Proxy mit HTTPS, der WebSocket-Upgrades weiterleitet, Puffern für `/v1/share/`, `/v1/mcp/` und `/mcp/` abschaltet, ein Read-Timeout über 30 s hat und `/mcp/`-Adressen nicht ins Access-Log schreibt.

#!/bin/sh
# Startet als root, gibt /data an den Benutzer app und startet den Server ohne root-Rechte.
set -e
if [ "$(id -u)" = "0" ]; then
  mkdir -p /data
  chown -R app:app /data
  exec setpriv --reuid=app --regid=app --init-groups dotnet /app/Elio.SyncServer.dll "$@"
fi
exec dotnet /app/Elio.SyncServer.dll "$@"

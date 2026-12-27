#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"
umask 077
if [[ ! -e .env ]]; then
  printf 'PGPASSWORD=%s\n' "$(openssl rand -hex 24)" > .env
fi
for n in {1..45};do docker info >/dev/null 2>&1 && break; sleep 2; done
docker compose up --build -d
for n in {1..90}; do
 if curl -fsS http://127.0.0.1:8082/lab -H 'Content-Type: application/json' -d '{"op":"status","room":"MATH"}' 2>/dev/null |grep -q '"cache":true';then
   echo "LearnLoop Pro is up. Open port 8082 in the Ports panel."
   if [[ -z "${GEMINI_API_KEY:-}" ]];then echo "Set GEMINI_API_KEY as a Codespaces secret for live hints.";fi
   exit 0
 fi
 sleep 2
done
docker compose logs --tail=20 app
exit 1

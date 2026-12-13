#!/usr/bin/env bash
# Checks each site; any non-2xx/3xx or >30s timeout = down. Writes status/<site>.json and appends history/<site>.csv.
# On a state change (up<->down) POSTs JSON to $WEBHOOK_URL with "Authorization: Bearer $WEBHOOK_SECRET".
set -uo pipefail
mkdir -p status history
while IFS=, read -r site url; do
  [ -z "$site" ] && continue
  now=$(date -u +%FT%TZ)
  out=$(curl -s -o /dev/null -L --max-time 30 -w '%{http_code} %{time_total}' "$url" 2>/dev/null); read -r code secs <<< "$out"; secs=${secs:-30}
  code=${code:-000}
  if [[ "$code" =~ ^[23][0-9][0-9]$ ]]; then st=up; else st=down; fi
  prev=$(jq -r '.status // "unknown"' "status/$site.json" 2>/dev/null || echo unknown)
  jq -n --arg site "$site" --arg url "$url" --arg status "$st" --arg code "$code" --arg secs "$secs" --arg time "$now" \
    '{site:$site,url:$url,status:$status,http_code:($code|tonumber),response_s:($secs|tonumber),checked:$time}' > "status/$site.json"
  [ -f "history/$site.csv" ] || echo "time,status,http_code,response_s" > "history/$site.csv"
  echo "$now,$st,$code,$secs" >> "history/$site.csv"
  echo "$site $st ($code, ${secs}s) prev=$prev"
  if [ "$prev" != "unknown" ] && [ "$prev" != "$st" ]; then
    body=$(jq -n --arg site "$site" --arg url "$url" --arg status "$st" --arg code "$code" --arg time "$now" \
      '{source:"rock-uptime",site:$site,url:$url,status:$status,http_code:($code|tonumber),time:$time}')
    if [ -n "${WEBHOOK_SECRET:-}" ]; then
      curl -sS -m 20 -o /dev/null -w "webhook %{http_code}\n" -X POST "$WEBHOOK_URL" \
        -H "Content-Type: application/json" -H "Authorization: Bearer $WEBHOOK_SECRET" -d "$body" || echo "webhook failed"
    else
      echo "WEBHOOK_SECRET not set; skipping webhook"
    fi
  fi
done < sites.csv

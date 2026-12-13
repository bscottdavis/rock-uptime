# rock-uptime

Free 5-minute uptime checks for three Rock RMS sites (public URLs only; this repo holds no secrets).

- `sites.csv` – sites to check
- `status/<site>.json` – latest result
- `history/<site>.csv` – every check
- On up↔down changes the workflow POSTs JSON to a webhook using the `WEBHOOK_SECRET` Actions secret.

CLI: `gh run list -R bscottdavis/rock-uptime`, `gh run view <id> --log`, `gh workflow run "Rock uptime check" -R bscottdavis/rock-uptime`.

# CrateOS Automation, Scripts & Cron Pipeline

## 1. Interactive SSH Boot Banner (`scripts/crate-boot-banner.sh`)
Triggered on interactive SSH logins (`SHLVL == 1` in `~/.bashrc`) with `~/.hushlogin` suppressing Ubuntu's default MOTD. Non-interactive sessions (`scp`, `rsync`, `sftp`, cron) and nested subshells (`SHLVL > 1`) are bypassed cleanly.

### Key Features
- **Typography & Pacing:** Draws `CrateOS` in **Pirata One** blackletter (with a ~1-in-10 rare **Manufacturing Consent** drop via `CRATE_FONT=main|rare`), rising dim then sweeping bright white with a crimson cross highlight, followed by Fallout-style typed status lines (`CRATE_SPEED` multiplier supported; press any key to skip).
- **Live Telemetry & Honest Faults:** Reads GPU temperatures (`RTX 3070`, `Tesla P40`), MergerFS mount & usage (`NOT MOUNTED` if unmounted), `crate-gluetun` / `gluetun` health/running state, uptime, and `/var/run/reboot-required`. Any missing signal, unmounted pool, or unhealthy VPN increments `FAULTS` and switches status to `DEGRADED`.
- **Terminal Bell Jingle:** Emits `\a` at completion so clients configured with `bellStyle: "audible"` and a local `bellSound` WAV (e.g., `C:\Sounds\crate-boot.wav`, with `assets/crate-boot-jingle.wav` archived in the repo) play a boot sting.

---

## 2. Scheduled Host Automation & AI Ops
| Script / Workflow | Schedule / Trigger | Purpose & Behavior |
| :--- | :--- | :--- |
| `scripts/crate-telemetry.sh` | Every 5 min | Fast host/hardware telemetry sampling. |
| `scripts/crate-collect.sh` | 10m / 15m / Weekly | Snapshots container states (`[FAIL]`/`[WARN]`), appends rolling telemetry (`vitals.csv`), and computes weekly trend anomalies. |
| `scripts/crate-power-mode.sh auto` | Every 15 min | Evaluates active SSH sessions, CPU/GPU load, and Jellyfin playback; applies night (`00:00–07:00`) and weekday midday (`11:00–14:00`) power/eco adjustments and unloads idle Ollama models. |
| `scripts/crate-special-sauce-nfo.sh` | Every 15 min (`*/15`) | Ensures `tvshow.nfo` files under `/mnt/storage/media/special_sauce` include `<mpaa>XXX</mpaa>` and `<tag>XXX</tag>`. |
| `scripts/crate-sec-audit.sh` | Daily `03:00` | Audits SSH/fail2ban, WireGuard/Tailscale, Gluetun VPN exit/kill-switch, DNS, port/account drift, HTTP endpoints, and TLS certs. |
| `scripts/crate-overseer.py` | Daily `06:45` | Deterministically grades host health (`GREEN`/`WARN`/`CRITICAL`) and summarizes findings via Ollama (`keep_alive: 2m`). |
| `scripts/crate-morning-briefing.sh` | Daily `07:00` | Compiles the morning operational briefing. |
| `scripts/crate-advisor.py` | Weekly Sun `08:00` | Produces capacity, thermal, and infrastructure recommendations. |
| `scripts/crate-storage-deep.sh` | Sun `02:00` / 1st `02:30` | Runs SMART self-tests, records drive health (`smart.csv`), checks MergerFS branches, and scans `dmesg`/kernel logs for HBA/I/O/Xid errors. |
| `scripts/crate-memory-reflect.py` | Nightly | Distills durable user/project memory updates from recent AI interactions. |
| `scripts/git-sync.sh` | Hourly (`0 * * * *`) | Syncs clean tracked repository changes; output logged to `~/crateos-logs/git-sync.log`. |

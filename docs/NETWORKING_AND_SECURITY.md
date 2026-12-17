# CrateOS Networking & Security Architecture

## 1. Two-Plane Access Model
CrateOS separates public-facing services from administrative control so no management interface is ever exposed to the open internet:
- **Public Ingress Plane:** Encrypted HTTPS traffic enters through Cloudflare DNS and a reverse proxy (Nginx Proxy Manager), routing strictly to approved user-facing apps (Jellyfin, Seerr, Open WebUI, Immich, Navidrome).
- **Zero-Trust Admin Plane:** SSH, Docker management, *arr apps, qBittorrent, and host telemetry are accessible exclusively over **Tailscale** (and WireGuard tunnels), never via public port forwarding.

## 2. Download Kill-Switch Isolation (`crate-gluetun`)
Torrent and indexer traffic (`qbittorrent`, `prowlarr`) shares the network namespace of `crate-gluetun` (`network_mode: service:crate-gluetun`). If the VPN tunnel drops, traffic has no fallback route to the host interface—preventing IP leaks at the container networking layer rather than relying on application-level proxy settings.

## 3. Daily Security & Drift Auditing (`scripts/crate-sec-audit.sh`)
Runs daily at `03:00` and logs deterministic `[PASS]` / `[WARN]` / `[FAIL]` checks consumed by `crate-overseer.py`:
- SSH authentication logs and `fail2ban` status
- WireGuard, Tailscale, and Gluetun VPN exit IP / kill-switch verification
- DNS resolver integrity (AdGuard / upstream)
- Listening-port and sudoers/account drift against accepted host baselines
- Public endpoint HTTP status and TLS certificate expiration windows

## 4. Secret Hygiene & GitOps Guardrails
- Local secrets (`.env`, `config/crate.conf`, local API scripts) and rotated logs (`*.log.*`) are excluded in `.gitignore`.
- Hourly `git-sync.sh` output is redirected outside the repository (`~/crateos-logs/git-sync.log`) so operational diffs never enter the Git working tree.
- `.github/workflows/guard.yml` runs automated CI checks on push to catch accidental credential commits.

# CrateOS Engineering & Troubleshooting Log

Real-world hardware, OS, and infrastructure problems encountered while scaling CrateOS from a Windows desktop mini-Docker setup to an eBay X99/Xeon dual-GPU server—and the permanent fixes implemented for each.

## 1. X99-E Power-Loss BIOS Resets & Unattended Boot Recovery
- **Symptom:** After power interruptions, the ASUS X99-E motherboard dropped BIOS settings and stalled on boot waiting for manual keyboard input (`F1` / GRUB menu), leaving the headless server unreachable remotely.
- **Root Cause:** Depleted CR2032 CMOS battery plus default GRUB `recordfail` infinite timeout and flaky third-party USB Wi-Fi DKMS modules (`aic8800` / `aic8800dc`).
- **Fix:** Replaced the CR2032 battery, locked BIOS settings (*Above 4G Decoding* enabled for 24 GB P40 BAR addressing, *Restore AC Power Loss*, *Wait for 'F1' If Error* disabled), set `GRUB_RECORDFAIL_TIMEOUT=5` with `update-grub`, purged `aic8800` DKMS modules, and rebuilt initramfs.

## 2. Dual-GPU Workload Contention & Overnight Idle Draw
- **Symptom:** Running local LLMs and Jellyfin hardware transcoding without strict boundaries risked VRAM OOMs, while leaving 24 GB weights loaded overnight wasted idle power.
- **Fix:** Permanently isolated `crate-ollama` to the Tesla P40 and media/visual workloads to the RTX 3070 via NVIDIA GPU UUIDs. Added `crate-power-mode.sh` (15-minute cron) to unload idle Ollama models during overnight/eco windows so the P40 drops to P8 (~10 W idle) and auto-wakes on SSH, GPU, or Jellyfin activity.

## 3. Eliminating LLM Hallucinations & Router VRAM Thrashing
- **Symptom:** Running a small-active-parameter MoE (`qwen3:30b-a3b`) as a single all-purpose model caused tool-output hallucinations; using an LLM-judged router between two 24 GB-class models would thrash VRAM on every prompt.
- **Fix:** Migrated to `gemma4:26b` (`Dumbledore Fast`) + `qwen3.8:27b` (`Dumbledore Dev`) fronted by a zero-overhead regex Router Model (`dumbledore-auto`) in Open WebUI.

## 4. Interactive SSH Banner Breaking Non-Interactive Tools & Subshells
- **Symptom:** Running a boot animation directly from `~/.bashrc` can break `scp`/`rsync` transfers and replay inside every nested subshell (`SSH_CONNECTION` persists across subshells).
- **Fix:** Guarded `scripts/crate-boot-banner.sh` with interactive TTY checks and `(( SHLVL == 1 ))`, suppressed Ubuntu's default MOTD via `~/.hushlogin`, and added honest fault detection (`DEGRADED`, `NOT MOUNTED`, `/var/run/reboot-required`) plus any-key skip.

## 5. GitOps Log-Rotation Secret Leak Prevention
- **Symptom:** `.gitignore` ignored `*.log`, which missed rotated logs (`git-sync.log.1`). Because `git-sync.sh` stages with `git add -A`, rotated logs containing local diffs could be staged automatically.
- **Fix:** Added `*.log.*` to `.gitignore`, moved `git-sync.sh` log output completely outside the repository (`~/crateos-logs/git-sync.log`), and audited tracked/staged files against `.github/workflows/guard.yml`.

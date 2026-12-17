# CrateOS System Architecture

## 1. Design Philosophy & Hardware Isolation
CrateOS runs on an **ASUS X99-E** workstation/server powered by an **Intel Xeon E5-2697 v4 (18C / 36T @ 2.30 GHz)** and **48 GB DDR4** under **Ubuntu 24.04.4 LTS**. Above 4G Decoding is enabled in BIOS to support large MMIO/BAR addressing required by high-VRAM accelerators.

Rather than sharing GPUs dynamically across competing workloads, CrateOS enforces explicit hardware separation:
- **GPU 1 — NVIDIA Tesla P40 (24 GB VRAM):** Dedicated to local LLM inference via `crate-ollama`. Holds `gemma4:26b` (18 GB MoE) and `qwen3.8:27b` (17 GB dense) alongside `nomic-embed-text:latest` (274 MB) for embeddings/RAG. During idle windows (`crate-power-mode.sh`), models are unloaded so the P40 drops into low-power state (~10 W idle).
- **GPU 0 — NVIDIA RTX 3070 (8 GB VRAM):** Dedicated to media encoding/transcoding (NVENC) and visual/3D workloads (ComfyUI and downstream rendering pipelines) without contending with LLM weights or KV cache on the P40.
- **Storage Hierarchy:**
  - **OS & Inference Weights:** 1 TB Silicon Power SATA SSD (`sde`) for Ubuntu OS, Docker persistent configs, and fast model loads.
  - **Bulk Storage:** 24 TB MergerFS pool (`/mnt/storage`, 2× 6 TB Seagate + 1× 8 TB HGST SAS attached via an **LSI SAS2308** HBA).

---

## 2. Local AI Stack & `dumbledore-auto` Routing
Open WebUI provides a unified interface backed by Ollama, SearXNG web search, and an isolated **`open-terminal`** execution environment.

### Model Roles & Configuration
- **`Dumbledore` (`dumbledore-auto`) — Router Model:** Single entry point in the chat selector. Uses a **Pattern (regex)** rule rather than an LLM-judged condition to avoid per-turn VRAM thrashing on a single 24 GB P40. Once a conversation branch matches a technical/coding/engineering keyword (or explicit override token), it routes to **`Dumbledore Dev`** for the remainder of that thread; casual/general chats stay on **`Dumbledore Fast`**.
- **`Dumbledore Fast` (`gemma4:26b`):** MoE architecture (~3.8B active parameters per token); configured with `num_ctx: 32768`, native vision, tool calling, and thinking enabled. Handles everyday chat, notes, pasted screenshots/photos, and tool calls quickly.
- **`Dumbledore Dev` (`qwen3.8:27b`):** Dense 27B reasoning/coding model; configured with `num_ctx: 32768`, native vision, tool calling, and thinking enabled. Targets multi-step coding, debugging (`Python`, `C++`, `Luau`, `MATLAB`, `Bash`, `Docker`), and `MEEN` engineering math/analysis.

### Security & Tool Boundaries
- High-privilege built-in tools (`Tool Creation`, `Model Creation`, `Users`) are disabled on worker presets.
- Public signups are disabled in Open WebUI authentication settings.
- Host inspection mounts `CrateOS/` read-only (`/mnt/crateos`) rather than exposing the Docker socket or root shell to the LLM.

---

## 3. Media Acquisition, Isolation & Metadata Pipeline
CrateOS separates general multi-user media from adult anime (`special_sauce`) at both the filesystem and service level:
- **Storage & Mounts:** Isolated host directory `/mnt/storage/media/special_sauce` (mode `775`, owned by `serverman:serverman`).
  - `qbittorrent` mounts `/mnt/storage:/data` and assigns category `special-sauce` to `/data/media/special_sauce` (fed via Prowlarr `sukebei.nyaa.si` outside automated Sonarr series pulls).
  - `jellyfin` mounts `/mnt/storage/media:/data` and maps a dedicated **Special Sauce** (`Shows`) library to `/data/special_sauce` with AniDB/AniList prioritized and library access restricted per user account.
- **Automated NFO Tagging (`scripts/crate-special-sauce-nfo.sh`):** Runs every 15 minutes via cron to create or update `tvshow.nfo` entries in `/mnt/storage/media/special_sauce` with `<mpaa>XXX</mpaa>` and `<tag>XXX</tag>`.

---

## 4. Networking, Access & Secret Hygiene
- **Zero-Trust & Ingress:** Tailscale and WireGuard provide encrypted administrative access; reverse proxy / Cloudflare handles public ingress where enabled, while Gluetun isolates torrent client traffic behind a VPN kill-switch.
- **Repository & Log Hygiene:** `.env`, local credentials, and `*.log.*` rotated logs are excluded via `.gitignore` and CI guards (`.github/workflows/guard.yml`). Hourly `git-sync.sh` logs are redirected to `~/crateos-logs/git-sync.log` so operational logs never pollute the repository working tree.

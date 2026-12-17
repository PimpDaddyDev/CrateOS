<p align="center">
  <img src="assets/CrateOS%20Logo.png" alt="CrateOS Logo" width="160" />
</p>

# CrateOS — Self-Hosted Dual-GPU AI & Autonomous Homelab

![Guard](https://github.com/awarebosanko/CrateOS/actions/workflows/guard.yml/badge.svg)
![Host](https://img.shields.io/badge/Host-Ubuntu%2024.04.4%20LTS-E95420?logo=ubuntu&logoColor=white)
![GPU](https://img.shields.io/badge/AI%20GPU-Tesla%20P40%2024GB-76B900?logo=nvidia&logoColor=white)
![Media](https://img.shields.io/badge/Media%20GPU-RTX%203070%208GB-76B900?logo=nvidia&logoColor=white)
![Router](https://img.shields.io/badge/Router-dumbledore--auto-111827)

Production containerized Ubuntu 24.04.4 server engineered for **hardware-isolated dual-GPU workloads**, **auto-routed local LLM inference**, **zero-trust remote access**, and **autonomous host operations** (continuous telemetry, SMART storage diagnostics, daily security auditing, activity-aware power management, and AI-assisted infrastructure reviews).

---

## The Grand Library (Engineering Docs)

| Document | Scope |
| :--- | :--- |
| **[System Architecture](docs/ARCHITECTURE.md)** | Bare-metal hardware, ASUS X99-E 4G Decoding/BAR setup, permanent GPU UUID pinning, LSI SAS2308 HBA, and 24 TB MergerFS pool |
| **[AI Pipeline ("Dumbledore")](docs/AI_PIPELINE.md)** | Tesla P40 isolation, `dumbledore-auto` regex router (`gemma4:26b` + `qwen3.8:27b`), `open-terminal` sandboxing, SearXNG, and read-only `/mnt/crateos` ops |
| **[Automation & Cron Suite](docs/AUTOMATION.md)** | 12-job host cron pipeline (`vitals.csv` → trends → overseer → advisor), activity-aware power state machine, and SSH boot telemetry |
| **[Networking & Security](docs/NETWORKING_AND_SECURITY.md)** | Two-plane ingress model, Tailscale zero-trust admin plane, `crate-gluetun` VPN kill-switch isolation, daily drift baselines, and GitOps secret hygiene |
| **[Engineering & Troubleshooting Log](docs/ENGINEERING_LOG.md)** | Real-world hardware and OS fixes: X99 CMOS/GRUB unattended recovery, HBA thermals, VRAM-thrashing mitigation, `SHLVL == 1` guards, and log-rotation scrubbing |
| **[Architecture Roadmap](crateos_architecture_roadmap.md)** | Long-term R&D: n8n arXiv/morning-briefing agents, Navidrome pipeline, direct-ingress migration, and future MAVLink/ROS 2 UAV mission planning |

---

## Origin & Design Philosophy

CrateOS started as a small Docker experiment running inside a Windows desktop, moved onto secondhand eBay X99/Xeon hardware, and evolved through months of hands-on hardware troubleshooting and systems engineering into a self-sustaining dual-GPU server.

This repository serves as both an **open-source homelab blueprint** built on accessible hardware and a **complete technical manual** documenting how every container, script, and safety boundary communicates.

---

## System Architecture

```mermaid
flowchart LR
    subgraph Ingress["Remote Access & Ingress"]
        CF["Cloudflare / Reverse Proxy"]
        TS["Tailscale Zero-Trust Admin"]
    end

    subgraph Compute["CrateOS Host (Xeon E5-2697 v4 · 48GB DDR4)"]
        direction TB
        GPU1["Tesla P40 (24GB VRAM)<br/>Ollama: gemma4:26b + qwen3.8:27b"]
        GPU0["RTX 3070 (8GB VRAM)<br/>Jellyfin NVENC · ComfyUI"]
        OWUI["Open WebUI (dumbledore-auto)<br/>Open Terminal · Read-Only /mnt/crateos"]
        OPS["12-Job Cron Suite<br/>Telemetry · Security · Power · SMART"]
    end

    subgraph Storage["Storage & Downloads"]
        VPN["Gluetun VPN Kill-Switch<br/>qBittorrent · Prowlarr"]
        POOL["24 TB MergerFS Pool<br/>LSI SAS2308 HBA"]
    end

    CF --> GPU0
    CF --> OWUI
    TS --> Compute
    OPS -- "Flat Reports & CSVs" --> OWUI
    OWUI --> GPU1
    VPN --> POOL
    GPU0 --> POOL

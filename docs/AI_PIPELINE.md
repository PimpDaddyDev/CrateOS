# CrateOS Local AI Pipeline ("Dumbledore")

## 1. Hardware Isolation & Model Routing
Local inference runs on an **NVIDIA Tesla P40 (24 GB VRAM)** via `crate-ollama`, pinned by permanent GPU UUID so LLM weights and KV caches never contend with the **RTX 3070 (8 GB)** handling NVENC transcoding and ComfyUI.

To avoid per-turn VRAM thrashing on a single 24 GB card, Open WebUI uses a **pattern-based Router Model (`dumbledore-auto`)** rather than an LLM-judged router:
- **`Dumbledore Fast` (`gemma4:26b`, 18 GB MoE):** Default route. Fast token generation with native vision, tool calling, thinking, and `num_ctx: 32768`. Handles daily chat, notes, pasted screenshots, web search, and tool calls.
- **`Dumbledore Dev` (`qwen3.8:27b`, 17 GB dense):** Routed automatically when a thread matches coding, debugging, scripting, or engineering math/coursework patterns. Configured with `num_ctx: 32768`, vision, tools, and thinking.
- **`nomic-embed-text:latest`:** Local vector embeddings for Knowledge Base / RAG retrieval.

## 2. Execution Sandbox & Read-Only Ops Boundary
- **`open-terminal` Sandbox:** Provides an isolated container with Python and shell access for running scripts, testing code, and iterating on tracebacks without touching the host OS.
- **Read-Only Host Visibility:** Open WebUI mounts `CrateOS/` read-only at `/mnt/crateos` and exposes telemetry, storage health, security audits, and media queues via `crate_manager_tool.py`—giving the model full operational awareness without root or Docker socket access.
- **Web Search & Memory:** Self-hosted **SearXNG** supplies private web search; `scripts/crate-memory-reflect.py` distills durable context from interactions into structured local memory.
- **Access Lockdowns:** Public signups are disabled, and high-privilege built-in tools (`Tool Creation`, `Model Creation`, `Users`) are turned off on worker presets.

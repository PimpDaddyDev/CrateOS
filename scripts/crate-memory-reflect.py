#!/usr/bin/env python3
import json, sqlite3, sys, time, urllib.request, uuid
from datetime import datetime, timezone

DB_PATH = "/mnt/storage/ai_models/open-webui/webui.db"
OLLAMA_URL = "http://127.0.0.1:11434/api/generate"
MODEL = "qwen3.8:27b"
USER_ID = "490d36ef-23b4-4657-96db-a56b836c8672"
PROFILE_PATH = "/mnt/storage/ai_models/memory/profile.md"

def parse_text(val):
    if not val or val == "null":
        return ""
    try:
        parsed = json.loads(val)
        if isinstance(parsed, str):
            return parsed
        if isinstance(parsed, list):
            return " ".join(c.get("text", "") for c in parsed if isinstance(c, dict))
    except Exception:
        pass
    return str(val)

def ask_ollama(prompt):
    payload = {"model": MODEL, "prompt": prompt, "stream": False, "think": False, "keep_alive": "2m", "options": {"num_ctx": 16384, "temperature": 0.1}}
    req = urllib.request.Request(OLLAMA_URL, data=json.dumps(payload).encode(), headers={"Content-Type": "application/json"})
    with urllib.request.urlopen(req, timeout=300) as resp:
        return json.loads(resp.read().decode()).get("response", "")

def write_profile(memories):
    ts = datetime.now(timezone.utc).strftime("%Y-%m-%d %H:%M UTC")
    lines = [f"# Dumbledore Persistent Memory Profile\n_Last updated: {ts}_\n"] + [f"- {m}" for m in memories]
    with open(PROFILE_PATH, "w", encoding="utf-8") as f:
        f.write("\n".join(lines) + "\n")

def main():
    backfill = "--backfill" in sys.argv
    cutoff = 0 if backfill else int(time.time()) - 93600
    conn = sqlite3.connect(DB_PATH, timeout=30)
    conn.execute("PRAGMA busy_timeout = 10000;")
    existing = [r[0].strip() for r in conn.execute("SELECT content FROM memory WHERE user_id = ? ORDER BY created_at ASC", (USER_ID,)) if r[0]]
    existing_lower = {e.lower() for e in existing}
    rows = conn.execute(
        "SELECT role, content, output FROM chat_message WHERE user_id = ? AND created_at >= ? ORDER BY created_at ASC LIMIT 80",
        (USER_ID, cutoff),
    ).fetchall()
    lines = []
    for role, content, output in rows:
        txt = parse_text(content) or parse_text(output)
        if role in ("user", "assistant") and txt:
            lines.append(f"{role.upper()}: {txt[:800]}")
    if not lines:
        write_profile(existing); conn.close(); print("[OK] No matching messages."); return
    prompt = ("Extract durable user memory as ONLY a JSON array of short factual strings (max 15). Include hardware/software setup, coding preferences, explicit corrections, and active projects. Skip ephemeral debugging and items already in Existing Memories.\n\n"
              f"Existing Memories:\n{json.dumps(existing[-50:])}\n\nMessages:\n{chr(10).join(lines)[:24000]}\n\nJSON array:")
    raw = ask_ollama(prompt).strip()
    s, e = raw.find("["), raw.rfind("]")
    if s == -1 or e == -1:
        conn.close(); print("[WARN] Non-JSON:", raw[:150]); return
    now, added = int(time.time()), 0
    for item in json.loads(raw[s:e+1]):
        if isinstance(item, str) and len(item.strip()) >= 8 and item.strip().lower() not in existing_lower:
            fact = item.strip()
            conn.execute("INSERT INTO memory (id, user_id, content, updated_at, created_at) VALUES (?, ?, ?, ?, ?)", (str(uuid.uuid4()), USER_ID, fact, now, now))
            existing.append(fact); existing_lower.add(fact.lower()); added += 1
    conn.commit(); conn.close(); write_profile(existing)
    print(f"[OK] Read {len(lines)} message(s); added {added} memory item(s).")

if __name__ == "__main__":
    main()

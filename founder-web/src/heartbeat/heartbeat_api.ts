// FH-1 browser glue: the one signed door /founder/v1/heartbeat, answers verified by the founder kernel inside api.post. Read-only. Any doubt = null ("no signal").
import { post } from "../api";
import { parseHeartbeat, type Heartbeat } from "./heartbeat_pure";
export async function heartbeat(): Promise<Heartbeat | null> {
  try {
    const r = await post("/founder/v1/heartbeat", {});
    if (r.status !== 200) return null;
    const raw = (r.body ?? {}) as { data?: unknown };
    return parseHeartbeat(raw && typeof raw === "object" && "data" in raw ? raw.data : raw);
  } catch { return null; }
}

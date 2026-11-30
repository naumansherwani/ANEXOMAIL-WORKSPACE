// FV9 FOUNDER KEY LOG, browser glue (founder-only, not a copy: the Desk reaches its doors through its own API layer). The checking itself is the founder kernel (keylog@1, a copy of the Desk keylog.rs): RFC 9162 inclusion + consistency proofs and the
// Ed25519 AND ML-DSA-65 signed C2SP head. This file only moves the answers of the three signed doors /founder/v1/keys/* to the kernel and keeps the public keys and the last verified head this browser saw.
// PINNING: the two public keys are pinned on first sight (trust on first use, the answer itself arrives in a signed envelope); a different key later is a refusal, never a silent update. Any doubt = unavailable, nothing is kept unless verified.
import { post } from "../api";
import { keylogView } from "../kernel";
import { parseKeyView, parsePrev, wanted, UNAVAILABLE, type KeyLogView } from "./keylog_pure";

export const UNAVAILABLE_TEXT = "Data unavailable";
export const KEYLOG_PREV_KEY = "anexo.founder.keylog.head";
export const KEYLOG_PIN_KEY = "anexo.founder.keylog.pin";
const HEX = /^([0-9a-f]{64}|)$/, HEXPQ = /^([0-9a-f]{3904}|)$/;

type Pins = { pub: string; pq: string };
function readPins(): Pins | null { try { const j = JSON.parse(window.localStorage.getItem(KEYLOG_PIN_KEY) ?? "null") as Pins | null; return j && HEX.test(j.pub) && HEXPQ.test(j.pq) ? j : null; } catch { return null; } }
function savePins(p: Pins) { try { window.localStorage.setItem(KEYLOG_PIN_KEY, JSON.stringify(p)); } catch { /* storage blocked: pinned for this view only */ } }
const refused = (why: string): KeyLogView => ({ state: "refused", why });
async function door(path: string, body: unknown): Promise<{ status: number; json: unknown }> {
  const r = await post("/founder/v1/keys/" + path, body);
  const raw = (r.body ?? {}) as { data?: unknown };
  return { status: r.status, json: raw && typeof raw === "object" && "data" in raw ? raw.data : raw };
}
/** Check the founder key log IN THIS BROWSER. Every answer is checked by the kernel; the log may grow but never shrink, fork or rewrite. */
export async function keyLog(): Promise<KeyLogView> {
  try {
    const st = await door("state", {});
    if (st.status === 403) return { state: "forbidden" };
    const j = st.json as { signed?: { state?: string; tree_size?: number }; pub?: string; pq_pub?: string } | null;
    const sg = j?.signed;
    if (st.status !== 200 || !sg || typeof j?.pub !== "string" || typeof j?.pq_pub !== "string" || !HEX.test(j.pub) || !HEXPQ.test(j.pq_pub)) return UNAVAILABLE;
    if (sg.state === "none" && j.pub === "") return { state: "empty" };
    if (j.pub === "") return UNAVAILABLE;                                  // a head exists but the server has no key to show: nothing can be trusted
    let pins = readPins();
    if (!pins) { pins = { pub: j.pub, pq: j.pq_pub }; savePins(pins); }
    else if (pins.pub !== j.pub) return refused("head_other_key");
    else if (pins.pq !== j.pq_pub) { if (pins.pq !== "") return refused("pq_other_key"); pins = { pub: pins.pub, pq: j.pq_pub }; savePins(pins); }   // the post-quantum key may be added once, never replaced
    const view = (inc: string, prev: string, cons: string) => keylogView({ pub: pins!.pub, pq_pub: pins!.pq, signed: JSON.stringify(sg), inclusions: inc, prev, cons }).then(parseKeyView);
    if (sg.state === "none") return view("[]", "", "");
    const size = typeof sg.tree_size === "number" ? sg.tree_size : 0;
    const nos = wanted(size); if (!nos.length) return UNAVAILABLE;
    const incs: unknown[] = [];
    for (let i = 0; i < nos.length; i += 8) {
      const part = await Promise.all(nos.slice(i, i + 8).map((n) => door("inclusion", { leaf_no: n, size })));
      for (const r of part) { if (r.status !== 200) return UNAVAILABLE; incs.push(r.json); }
    }
    let saved: string | null = null; try { saved = window.localStorage.getItem(KEYLOG_PREV_KEY); } catch { /* storage blocked: no past to compare */ }
    const prev = parsePrev(saved); let cons = "";
    if (prev) { const ps = (JSON.parse(prev) as { size: number }).size; if (ps < size) { const c = await door("consistency", { old: ps, new: size }); if (c.status !== 200) return UNAVAILABLE; cons = JSON.stringify(c.json); } }
    const v = await view(JSON.stringify(incs), prev, cons);
    if (v.state === "verified") { try { window.localStorage.setItem(KEYLOG_PREV_KEY, JSON.stringify({ size: v.size, root_b64: v.root_b64 })); } catch { /* storage blocked */ } }
    return v;
  } catch { return UNAVAILABLE; }
}

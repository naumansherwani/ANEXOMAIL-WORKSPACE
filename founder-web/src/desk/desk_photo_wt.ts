// HUB PART 3f, PHOTO OVER WEBTRANSPORT (SIDE: RESOLUTION HUB, 9 Dec 2026; his 9 Dec 01:14 order). A colleague's picture is asked on a SECOND stream of the WebTransport session the
// live Bridge already holds: same QUIC connection (HTTP/3, TLS 1.3, AES-256-GCM, X25519MLKEM768), no new handshake, no HTTP request per picture.
// Rule 52: the hello MAC is made by the Hub's Rust WASM kernel (stream_hello) and EVERY answer is a Desk-signed frame verified by the kernel (verify_photo_frame: pinned key, signed path
// /wt/bridge/photo, fresh clock, seq exactly last + 1). Nothing unverified leaves this file. The caller (desk_photo.ts) still checks the SHA-256 of the bytes against the signed digest.
// undefined = "not available over this stream right now": the caller then uses its signed HTTP/3 door (same data, same checks). No founder code, key or kernel.
import init, { stream_hello, verify_photo_frame } from "./kernel/anexomail_desk_kernel.js";
import { DESK_SESSION_KEY } from "./desk_pure";
import { DESK_PIN_KEY } from "./desk_kernel";
import { bridgeSession } from "./desk_stream";
import { PHOTO_WAIT_MS, photoLines, photoReqLine, readPhotoData, readPhotoFrame } from "./desk_photo_wt_pure";

type Waiting = { owner: string; size: string; done: (v: unknown | undefined) => void; timer: number };
type Stream = { wt: WebTransport; write: (line: string) => Promise<void>; queue: Waiting[]; lastSeq: number; dead: boolean; kill: () => void };
let cur: Stream | null = null;
let opening: Promise<Stream | null> | null = null;
const hex = (b: Uint8Array) => Array.from(b, (x) => x.toString(16).padStart(2, "0")).join("");
const read = (k: string) => { try { return window.localStorage.getItem(k); } catch { return null; } };

async function open(wt: WebTransport): Promise<Stream | null> {
  try {
    await init();
    const token = read(DESK_SESSION_KEY), pub = read(DESK_PIN_KEY);
    if (!token || !pub) return null;
    const bi = await wt.createBidirectionalStream();
    const w = bi.writable.getWriter(), enc = new TextEncoder();
    await w.write(enc.encode(stream_hello(token, hex(crypto.getRandomValues(new Uint8Array(16))), Math.floor(Date.now() / 1000))));
    const st: Stream = {
      wt, queue: [], lastSeq: 0, dead: false,
      write: (line) => w.write(enc.encode(line)),
      kill: () => {
        if (st.dead) return; st.dead = true; if (cur === st) cur = null;
        for (const q of st.queue.splice(0)) { window.clearTimeout(q.timer); q.done(undefined); }
        try { void w.abort(); } catch { /* closed */ }
      },
    };
    (async () => {
      try {
        const rd = bi.readable.getReader(), dec = new TextDecoder(); let buf = "";
        for (;;) {
          const { value, done } = await rd.read(); if (done || st.dead) break;
          buf += dec.decode(value, { stream: true });
          const sp = photoLines(buf); if (!sp) break;
          buf = sp.rest;
          for (const line of sp.lines) {
            if (line.startsWith("ERR ")) { st.kill(); return; }
            const f = readPhotoFrame(verify_photo_frame(pub, Math.floor(Date.now() / 1000), st.lastSeq, line));   // throws on any doubt: bad signature, wrong track, stale, out of order
            const q = st.queue.shift();
            if (!f || !q) { st.kill(); return; }
            st.lastSeq = f.seq; window.clearTimeout(q.timer);
            const a = readPhotoData(f.data, q.owner, q.size);
            if (a.kind === "bad") { q.done(undefined); st.kill(); return; }
            q.done(a.kind === "photo" ? a.photo : undefined);
          }
        }
      } catch { /* an unverified line or a closed stream: nothing is shown from it */ }
      st.kill();
    })();
    return st;
  } catch { return null; }
}

/** One picture over the live WebTransport session: the verified answer of the photo door (give it to parseGet), or undefined when this path is not available. */
export async function photoOverWt(owner: string, size: "small" | "big"): Promise<unknown | undefined> {
  const line = photoReqLine(owner, size); const wt = bridgeSession();
  if (!line || !wt) return undefined;
  if (cur && (cur.dead || cur.wt !== wt)) { cur.kill(); cur = null; }
  if (!cur) { opening ??= open(wt).finally(() => { opening = null; }); cur = await opening; }
  const st = cur; if (!st || st.dead) return undefined;
  return new Promise<unknown | undefined>((done) => {
    const w: Waiting = { owner, size, done, timer: window.setTimeout(() => st.kill(), PHOTO_WAIT_MS) };
    st.queue.push(w);
    st.write(line).catch(() => st.kill());
  });
}

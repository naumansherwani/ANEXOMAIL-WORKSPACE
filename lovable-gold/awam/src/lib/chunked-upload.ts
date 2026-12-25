// The network half of the big-file upload (rules in chunked-upload-pure.ts, server in server/rust/attachup_glue.rs).
// Road 1: WebTransport /wt/upload, one QUIC stream per part, 4 in parallel. Road 2: POST /file/attach/part (HTTP/3).
// A part that fails is sent again (up to 4 tries); the server keeps the parts it already has.
// K11.1 ATT-7 resume: the upload id comes from the file itself, so after a break (closed tab, lost network) the same file asks the engine which
// parts it already holds (file.attach.upload.state) and sends only the missing ones. K11.1 ATT-6: kind "evidence" sends appeal evidence on this road.
import { ApiError } from "@/lib/api";
import { missingParts, PARALLEL_PARTS, partCount, partRange, resumeText, wtFrame } from "@/lib/chunked-upload-pure";
import { rpc } from "@/lib/rpc";
import { attachErrorText } from "@/lib/mail-attachments-core";
import { verifyManifest, type AttachManifest, type ManifestCheck } from "@/lib/attach-manifest";
import { wtBaseUrl } from "@/lib/wt-url";

type Answer = { status: number; body: any };
export type ChunkedResult = { id: string; filename: string; size_bytes: number; deduped: boolean; scanned: boolean; manifest?: AttachManifest; checked?: ManifestCheck | null };

const hex = (b: ArrayBuffer) => Array.from(new Uint8Array(b), (x) => x.toString(16).padStart(2, "0")).join("");

function deviceSalt(): string {
  const fresh = () => hex(crypto.getRandomValues(new Uint8Array(16)).buffer);
  try {
    const k = "anexo.upload.salt";
    const v = localStorage.getItem(k);
    if (v && /^[0-9a-f]{32}$/.test(v)) return v;
    const n = fresh();
    localStorage.setItem(k, n);
    return n;
  } catch {
    return fresh(); // no storage here: this upload simply cannot resume after a reload
  }
}

async function openWt(): Promise<any | null> {
  const base = wtBaseUrl();
  const Ctor = (globalThis as any).WebTransport;
  if (!base || !Ctor) return null;
  try {
    const wt = new Ctor(`${base}/wt/upload`);
    await Promise.race([wt.ready, new Promise((_, no) => setTimeout(() => no(new Error("wt timeout")), 4000))]);
    return wt;
  } catch {
    return null;
  }
}

async function overWt(wt: any, header: Record<string, string>, bytes: Uint8Array): Promise<Answer> {
  const stream = await wt.createBidirectionalStream();
  const writer = stream.writable.getWriter();
  await writer.write(wtFrame(header, bytes));
  await writer.close();
  const text = await new Response(stream.readable).text();
  return JSON.parse(text) as Answer;
}

async function overHttp(api: string, header: Record<string, string>, bytes: Uint8Array, signal?: AbortSignal): Promise<Answer> {
  const res = await fetch(`${api}/file/attach/part`, { method: "POST", headers: header, body: bytes as unknown as BodyInit, signal });
  const body = await res.json().catch(() => null);
  return { status: res.status, body };
}

/** The same file sent twice at once (picked twice in one message) shares ONE upload: the second caller waits for the first answer. */
const inflight = new Map<string, Promise<ChunkedResult | null>>();

/** `null` = this server has no parts road right now (the caller shows a plain try-again line). */
export async function chunkedUpload(
  api: string,
  token: string,
  file: File,
  opts: { onProgress?: (pct: number) => void; signal?: AbortSignal; kind?: "attachment" | "evidence" } = {},
): Promise<ChunkedResult | null> {
  const key = `${opts.kind ?? "attachment"}|${file.name}|${file.size}|${file.lastModified}|${file.type}`;
  const running = inflight.get(key);
  if (running) return running;
  const p = sendFile(api, token, file, opts).finally(() => inflight.delete(key));
  inflight.set(key, p);
  return p;
}

async function sendFile(
  api: string,
  token: string,
  file: File,
  opts: { onProgress?: (pct: number) => void; signal?: AbortSignal; kind?: "attachment" | "evidence" } = {},
): Promise<ChunkedResult | null> {
  const kind = opts.kind ?? "attachment";
  // a random salt of this device joins the file facts: the id is the same for the same file on this device (resume) and can never be
  // guessed or shared by another person (two people with the same file never meet on one upload row)
  const seed = new TextEncoder().encode(`${deviceSalt()}|${resumeText(file.name, file.size, file.lastModified, file.type, kind)}`);
  const id = hex(await crypto.subtle.digest("SHA-256", seed)).slice(0, 32);
  const parts = partCount(file.size);
  // ATT-7: the parts the engine already holds for this file are not sent again
  const have = await rpc<{ have: number[] }>("file.attach.upload.state", { upload_id: id, parts })
    .then((r) => (Array.isArray(r?.have) ? r.have : []))
    .catch(() => [] as number[]);
  const todo = missingParts(parts, have);
  let wt = await openWt();
  let received = 0;
  let finished: ChunkedResult | null = null;
  let unavailable = false;
  const own: string[] = new Array(parts).fill("");

  const sendPart = async (i: number): Promise<void> => {
    const [from, to] = partRange(i, file.size);
    const bytes = new Uint8Array(await file.slice(from, to).arrayBuffer());
    const header: Record<string, string> = {
      authorization: `Bearer ${token}`,
      "x-upload-id": id,
      "x-part": String(i),
      "x-parts": String(parts),
      "x-total-bytes": String(file.size),
      "x-file-name": encodeURIComponent(file.name),
      "x-file-type": file.type || "application/octet-stream",
      "x-part-sha256": hex(await crypto.subtle.digest("SHA-256", bytes)),
      "x-upload-kind": kind,
    };
    own[i] = header["x-part-sha256"];
    let last: Answer | null = null;
    for (let attempt = 0; attempt < 4; attempt++) {
      if (opts.signal?.aborted) throw new ApiError("Cancelled.", 0, "aborted");
      try {
        last = wt ? await overWt(wt, header, bytes) : await overHttp(api, header, bytes, opts.signal);
      } catch {
        // a broken QUIC session falls to HTTP/3 for the rest of this file
        wt = null;
        last = null;
      }
      const data = last?.body?.result?.data;
      if (data?.id) {
        finished = data as ChunkedResult;
        return;
      }
      if (last && last.status >= 200 && last.status < 300) {
        opts.onProgress?.(Math.min(99, Math.round((++received / parts) * 100)));
        return;
      }
      const code: string | undefined = last?.body?.error?.code;
      if (last && (last.status === 404 || code === "chunked_not_in_plan")) {
        unavailable = true;
        return;
      }
      if (code === "assembling") return; // another part of this file is joining it
      if (last && last.status < 500 && !["part_hash_mismatch", "bad_part", "upload_stalled", "upload_aborted"].includes(code ?? "")) {
        throw new ApiError(attachErrorText(code, last.body?.error?.message ?? "", last.body?.error?.limit_bytes), last.status, code);
      }
      await new Promise((r) => setTimeout(r, 500 * 2 ** attempt));
    }
    throw new ApiError("The upload could not be completed. Check your connection and try again.", last?.status ?? 0, "network");
  };

  try {
    // the own SHA-256 of a part the engine already held is still needed for the root check at the end
    for (const i of have) {
      if (i >= 0 && i < parts && !todo.includes(i)) {
        const [from, to] = partRange(i, file.size);
        own[i] = hex(await crypto.subtle.digest("SHA-256", new Uint8Array(await file.slice(from, to).arrayBuffer())));
        received++;
      }
    }
    // every part was already there: the last one is sent again so the engine joins the file and answers it (it is stored once, "same")
    const queue = todo.length ? todo : [parts - 1];
    // the first missing part alone: it tells whether this road exists for this server and plan
    await sendPart(queue[0]);
    if (unavailable) return null;
    let next = 1;
    const worker = async () => {
      while (next < queue.length) await sendPart(queue[next++]);
    };
    await Promise.all(Array.from({ length: PARALLEL_PARTS }, worker));
  } finally {
    try {
      wt?.close();
    } catch {
      /* already closed */
    }
  }
  if (!finished) throw new ApiError("The upload could not be completed. Please try again.", 0, "network");
  // E265: this device recomputes the RFC 9162 root of its own part hashes and checks the server's manifest and its signed head
  const done = finished as ChunkedResult;
  const checked = await verifyManifest(own, done.manifest);
  if (checked && !checked.ok) {
    throw new ApiError("The file on the server is not the file you sent. Please send it again.", 0, "manifest_mismatch");
  }
  opts.onProgress?.(100);
  return { ...done, checked };
}

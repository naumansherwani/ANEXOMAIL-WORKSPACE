/**
 * G38 — bheji jane wali mail ke attachments (browser <-> Rust).
 *   POST {BASE}/file/attach       (raw bytes, progress ke saath)   -> id
 *   GET  {BASE}/file/attach/get   (Bearer; blob se save)
 *   RPC  mail.attach.limits / mail.attach.remove
 * Server hi asli faisla karta hai (type, virus, quota, dedup); qaide `mail-attachments-core.ts`.
 */
import { useQuery } from "@tanstack/react-query";

import { ApiError, sessionToken } from "@/lib/api";
import { rpc } from "@/lib/rpc";
import { kernelIfReady, getKernel } from "@/lib/kernel/boot";
import { SNIFF } from "@/lib/kernel/kernel";
import { chunkedUpload } from "@/lib/chunked-upload";
import { PART_BYTES, useChunked } from "@/lib/chunked-upload-pure";
import { attachErrorText, type AttachLimits } from "@/lib/mail-attachments-core";
import { cleanPhoto } from "@/lib/photo-strip";

const BASE = (import.meta.env["VITE_API_URL"] as string | undefined)?.replace(/\/$/, "") ?? "";

export type AttachLimitsResponse = AttachLimits & {
  plan?: string;
  org_limit_bytes?: number;
  org_used_bytes?: number;
  storage_ready?: boolean;
  scanning?: boolean;
};

export function useAttachLimits(enabled = true) {
  return useQuery<AttachLimitsResponse>({
    queryKey: ["mail", "attach-limits"],
    enabled,
    staleTime: 5 * 60_000,
    retry: false,
    queryFn: () => rpc<AttachLimitsResponse>("mail.attach.limits", {}),
  });
}

export type UploadResult = { id: string; filename: string; size_bytes: number; deduped: boolean; scanned: boolean };

/** Ek file upload; progress 0..100. Reject par `ApiError` (message insaani, code server ka). */
export async function uploadAttachment(
  chosen: File,
  opts: { onProgress?: (pct: number) => void; signal?: AbortSignal } = {},
): Promise<UploadResult> {
  // O-86 (his 24 Dec 2026 05:30 word): on Business Max a photo loses its place and device details here, before it leaves.
  const file = await cleanPhoto(chosen);
  // WASM kernel pre-flight (Rule 52): asli bytes dekho — exe / naam-bytes mismatch upload se PEHLE rok do. Server phir bhi akhri faisla karta hai.
  void getKernel(); // pehli file par kernel load shuru; tayyar na ho to seedha upload (kabhi rukawat nahi)
  const k = kernelIfReady();
  if (k) {
    try {
      const head = new Uint8Array(await file.slice(0, 4096).arrayBuffer());
      const verdict = k.sniff(file.name, head);
      if (verdict === SNIFF.EXECUTABLE) throw new ApiError("Programs and scripts cannot be attached.", 415, "executable_blocked");
      if (verdict === SNIFF.MISMATCH) throw new ApiError("This file's contents do not match its name, so it was not uploaded.", 415, "type_mismatch");
    } catch (e) {
      if (e instanceof ApiError) throw e;
      /* kernel error => server ka faisla */
    }
  }
  // Business and above, big file: parts over WebTransport (HTTP/3 fallback). Basic and Pro keep the single upload below.
  const tok = sessionToken.get();
  if (tok && file.size > PART_BYTES) {
    const limits = await rpc<AttachLimitsResponse>("mail.attach.limits", {}).catch(() => null);
    if (useChunked(limits?.plan, file.size)) {
      const done = await chunkedUpload(BASE, tok, file, opts);
      if (done) return done;
    }
  }
  return new Promise((resolve, reject) => {
    const token = sessionToken.get();
    if (!token) return reject(new ApiError("Please sign in again.", 401, "unauthorized"));
    const xhr = new XMLHttpRequest();
    xhr.open("POST", `${BASE}/file/attach`);
    xhr.setRequestHeader("authorization", `Bearer ${token}`);
    xhr.setRequestHeader("x-file-name", encodeURIComponent(file.name));
    xhr.setRequestHeader("x-file-type", file.type || "application/octet-stream");
    xhr.responseType = "text";
    xhr.upload.onprogress = (e) => {
      if (e.lengthComputable && opts.onProgress) opts.onProgress(Math.min(99, Math.round((e.loaded / e.total) * 100)));
    };
    xhr.onerror = () => reject(new ApiError("Could not reach the server. Check your connection.", 0, "network"));
    xhr.ontimeout = () => reject(new ApiError("The upload took too long.", 0, "timeout"));
    xhr.onabort = () => reject(new ApiError("Cancelled.", 0, "aborted"));
    xhr.onload = () => {
      let body: any = null;
      try {
        body = JSON.parse(xhr.responseText);
      } catch {
        /* non-JSON (proxy error page) */
      }
      if (xhr.status >= 200 && xhr.status < 300 && body?.result?.data?.id) {
        opts.onProgress?.(100);
        return resolve(body.result.data as UploadResult);
      }
      const code: string | undefined = body?.error?.code;
      const limit: number | undefined = body?.error?.limit_bytes;
      const serverMsg: string = body?.error?.message ?? "";
      const message =
        xhr.status === 413 && !code
          ? "This file is too large to upload."
          : attachErrorText(code, serverMsg, limit);
      reject(new ApiError(message, xhr.status, code));
    };
    opts.signal?.addEventListener("abort", () => xhr.abort());
    xhr.send(file);
  });
}

export async function removeAttachment(id: string): Promise<void> {
  await rpc("mail.attach.remove", { id });
}

/** Server se file ke bytes (Bearer ke saath). Download aur Preview dono isi ek darwaze se. */
export async function fetchAttachmentBlob(id: string): Promise<Blob> {
  const token = sessionToken.get();
  if (!token) throw new ApiError("Please sign in again.", 401, "unauthorized");
  let res: Response;
  try {
    res = await fetch(`${BASE}/file/attach/get?id=${encodeURIComponent(id)}`, { headers: { authorization: `Bearer ${token}` } });
  } catch {
    throw new ApiError("Could not reach the server.", 0, "network");
  }
  if (!res.ok) {
    let code: string | undefined;
    try {
      code = (await res.json())?.error?.code;
    } catch {
      /* ignore */
    }
    throw new ApiError(
      code === "file_missing" || res.status === 404 ? "This file is no longer available." : "Could not download this file.",
      res.status,
      code,
    );
  }
  return res.blob();
}

export function saveBlob(blob: Blob, filename: string): void {
  const url = URL.createObjectURL(blob);
  const a = document.createElement("a");
  a.href = url;
  a.download = filename;
  a.rel = "noopener";
  document.body.appendChild(a);
  a.click();
  a.remove();
  window.setTimeout(() => URL.revokeObjectURL(url), 60_000);
}

/** Bheji hui (ya abhi staged) file download: Bearer ke saath fetch -> blob -> save. */
export async function downloadAttachment(id: string, filename: string): Promise<void> {
  saveBlob(await fetchAttachmentBlob(id), filename);
}

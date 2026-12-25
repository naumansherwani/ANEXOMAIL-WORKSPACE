// K11.1 ATT-4 (his 25 Dec 2026 05:50 word): EVERY package and EVERY size goes in parts (8 MiB; a small file is one part), each with its
// own SHA-256, in parallel over WebTransport (QUIC), with the HTTP/3 road as fallback. Pure rules only; the network lives in chunked-upload.ts.
export const PART_BYTES = 8 * 1024 * 1024;
export const PARALLEL_PARTS = 4;
export const CHUNK_PLANS = ["basic", "pro", "business", "business_pro", "business_premium", "business_max"];

/** Every package, every size from 1 byte (the size cap of the package is the server's, from the E201 package facts). */
export const useChunked = (plan: string | null | undefined, size: number): boolean => CHUNK_PLANS.includes(plan ?? "") && size > 0;

/** The text an upload id is made from: the same file picked again gets the same id, so the server's stored parts are found (resume, ATT-7). */
export const resumeText = (name: string, size: number, lastModified: number, type: string, kind: string): string =>
  ["anexo-upload-v1", kind, String(size), String(lastModified), type, name].join("|");

/** The parts still to send: every index the server does not already hold. */
export const missingParts = (parts: number, have: readonly number[]): number[] => {
  const got = new Set(have.filter((i) => Number.isInteger(i) && i >= 0 && i < parts));
  return Array.from({ length: parts }, (_, i) => i).filter((i) => !got.has(i));
};

export const partCount = (size: number): number => Math.ceil(size / PART_BYTES);

export const partRange = (i: number, size: number): [number, number] => [i * PART_BYTES, Math.min(size, (i + 1) * PART_BYTES)];

/** One WebTransport stream: 4 bytes header length, the JSON header, then the raw bytes of the part. */
export function wtFrame(header: Record<string, string>, bytes: Uint8Array): Uint8Array {
  const h = new TextEncoder().encode(JSON.stringify(header));
  const out = new Uint8Array(4 + h.length + bytes.length);
  new DataView(out.buffer).setUint32(0, h.length);
  out.set(h, 4);
  out.set(bytes, 4 + h.length);
  return out;
}

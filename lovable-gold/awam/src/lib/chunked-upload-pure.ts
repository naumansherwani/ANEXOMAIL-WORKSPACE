// Business and above: a big attachment goes in parts (8 MiB), each with its own SHA-256, in parallel over WebTransport (QUIC),
// with the HTTP/3 road as fallback. Pure rules only; the network lives in chunked-upload.ts.
export const PART_BYTES = 8 * 1024 * 1024;
export const PARALLEL_PARTS = 4;
export const CHUNK_PLANS = ["business", "business_pro", "business_premium", "business_max"];

export const useChunked = (plan: string | null | undefined, size: number): boolean => CHUNK_PLANS.includes(plan ?? "") && size > PART_BYTES;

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

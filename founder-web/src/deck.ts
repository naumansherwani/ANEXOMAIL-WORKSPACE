// K11.3.C C-3 (28 Dec 2026): the founder deck client. Data only, no screen changes (his 12 Nov UI law: a founder screen changes only after his haan).
// Every call goes through api.ts net(): the Rust WASM kernel over WebTransport first, HTTP/3 fallback; every answer is checked Ed25519 AND ML-DSA-65 by readSigned.
// The engine side is server/founder/src/deck.rs (SQL E288). The nine dangerous writes need a fresh passkey grant bound to the exact change (passkey.ts step-up).
import { get, post, type WriteResult } from "./api";
import { DECK_READS, DECK_WRITES, DECK_NEEDS_PASSKEY, deckPath, type DeckRead, type DeckWrite, type DeckAnswer } from "./deck_pure";
export { DECK_READS, DECK_WRITES, DECK_NEEDS_PASSKEY, deckPath, type DeckRead, type DeckWrite, type DeckAnswer };

export async function deckRead<T = Record<string, unknown>>(door: DeckRead, q?: { state?: "all" | "draft" | "sent" | "escalated" | "held" }): Promise<DeckAnswer<T>> {
  const qs = q?.state ? `?state=${q.state}` : "";
  return (await get<DeckAnswer<T>>(deckPath(door) + qs)).data;
}

/** One write. The request id makes a repeat harmless: the engine answers the first result again and never runs it twice. */
export async function deckWrite(door: DeckWrite, args: Record<string, unknown>, opts: { id?: string; request?: string; grant?: string; nonce?: string; dry?: boolean } = {}): Promise<WriteResult> {
  if (DECK_NEEDS_PASSKEY.has(door) && !opts.dry && (!opts.grant || !opts.nonce)) throw new Error("This change needs a fresh passkey touch first.");
  const request = opts.request ?? crypto.randomUUID();
  return post(deckPath(door, opts.id), { args, request, grant: opts.grant ?? null, nonce: opts.nonce ?? null, dry: opts.dry === true });
}

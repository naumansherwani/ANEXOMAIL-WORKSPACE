// K11.3.C C-3: the pure part of the founder deck client (lists and paths), tested without the browser kernel.

export const DECK_READS = ["overview", "revenue/overview", "ai/credits/overview", "ai-agents", "ai-mail"] as const;
export const DECK_WRITES = ["ai-mail/approve", "movein/invoice"] as const;
export const DECK_NEEDS_PASSKEY: ReadonlySet<string> = new Set(DECK_WRITES);
export type DeckRead = (typeof DECK_READS)[number];
export type DeckWrite = (typeof DECK_WRITES)[number];
/** What a read answers: connected with its data, or the plain name of what is not connected yet (never an invented zero). */
export type DeckAnswer<T = Record<string, unknown>> = { door: string; connected: true; as_of: string; data: T } | { door: string; connected: false; missing: string; as_of: string };

export function deckPath(door: DeckRead | DeckWrite): string { return `/founder/v1/deck/${door}`; }

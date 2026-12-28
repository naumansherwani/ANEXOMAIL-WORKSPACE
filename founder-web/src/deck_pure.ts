// K11.3.C C-3: the pure part of the founder deck client (lists and paths), tested without the browser kernel.

export const DECK_READS = ["admin/overview", "ai/credits/overview", "support/replies", "crm/state", "overview", "mailboxes", "ai-agents", "ai-mail", "glitch/health", "org/state", "org/list", "perf/overview", "revenue/overview", "storage/volumes"] as const;
export const DECK_WRITES = ["support/replies/:id/replied", "movein/transition", "movein/schedule", "movein/mailbox", "movein/dns", "movein/runbook", "movein/exception", "crm/toggle", "org/kill-switch", "org/impersonate", "mailboxes/provision", "ai-mail/approve", "storage/volume", "movein/arm", "movein/rollback", "movein/invoice"] as const;
export const DECK_NEEDS_PASSKEY: ReadonlySet<string> = new Set(["crm/toggle", "org/kill-switch", "org/impersonate", "mailboxes/provision", "ai-mail/approve", "storage/volume", "movein/arm", "movein/rollback", "movein/invoice"]);
export type DeckRead = (typeof DECK_READS)[number];
export type DeckWrite = (typeof DECK_WRITES)[number];
/** What a read answers: connected with its data, or the plain name of what is not connected yet (never an invented zero). */
export type DeckAnswer<T = Record<string, unknown>> = { door: string; connected: true; as_of: string; data: T } | { door: string; connected: false; missing: string; as_of: string };

const UUID = /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i;

export function deckPath(door: DeckRead | DeckWrite, id?: string): string {
  if (door.includes(":id")) {
    if (!id || !UUID.test(id)) throw new Error("This item has no valid id.");
    return `/founder/v1/deck/${door.replace(":id", id.toLowerCase())}`;
  }
  return `/founder/v1/deck/${door}`;
}


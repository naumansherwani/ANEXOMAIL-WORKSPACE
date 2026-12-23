/**
 * Read receipts (his 24 Dec 2026 04:36 word: the Lovable setting "Read receipts" must really work; SQL E271, Rust mail.receipts.send).
 * When a person opens a conversation, the engine is asked ONCE per conversation to send the receipts that are due. The database alone
 * decides: the person's own "Read receipts" setting (default Off), the sender's own request, the sender's own address, once per mail.
 * Every package. Nothing is shown on screen; a failure changes nothing.
 */
import { rpc } from "@/lib/rpc";

const UUID = /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i;

/** The conversation id of a mail reading address (/app/mail/<folder>/<id>), or null. */
export function openedThread(pathname: string): string | null {
  const p = pathname.replace(/\/+$/, "").split("/").filter(Boolean);
  if (p.length !== 4 || p[0] !== "app" || p[1] !== "mail") return null;
  return UUID.test(p[3]) ? p[3].toLowerCase() : null;
}

const asked = new Set<string>();

/** Asks the engine once per conversation in this page; later opens of the same conversation ask nothing. */
export function sendDueReceipts(pathname: string): void {
  const id = openedThread(pathname);
  if (!id || asked.has(id)) return;
  asked.add(id);
  void rpc("mail.receipts.send", { thread_id: id }).catch(() => undefined);
}

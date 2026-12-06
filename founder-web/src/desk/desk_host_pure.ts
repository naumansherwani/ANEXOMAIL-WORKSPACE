// BL-R3A0-MIGRATE MIG-1 (SIDE: ADMIN DESK (RESOLUTION HUB)): ONE place in the Hub page for the Hub host name.
// The page uses the name it was served from, but only when that name is on the closed list; otherwise today's live name.
// So the same build works on the old name and, after the switch, on the new name, and a future name change is one line here.
// FR-8 (6 Dec 2026, MIG-23 REMOVAL FINAL PROCESS): the old name is ended for ever; the closed list holds ONE name and it is the default.
export const NEW_HOST = "commandcenteros.anexomail.com";
export const DEFAULT_HOST = NEW_HOST;
export const KNOWN_HOSTS: readonly string[] = [NEW_HOST];

/** The Hub host for a given page host name (closed list, any case); anything else gives the one Hub name. */
export function hubHost(pageHost?: string | null): string {
  const h = (pageHost ?? "").trim().toLowerCase();
  return KNOWN_HOSTS.includes(h) ? h : DEFAULT_HOST;
}

/** The host of this page (no browser = tests = today's live name). */
export const HUB_HOST: string = hubHost((globalThis as { location?: { hostname?: string } }).location?.hostname);

/** WebTransport address of the live Bridge stream, on the same name as the page. */
export function wtUrl(host: string = HUB_HOST): string { return `https://${host}:4400/wt/bridge`; }

/**
 * COMING SOON, his 21 Dec 2026 22:42 PKT word (written as he said it):
 * "JAHAN JAHAN PE MANAGED MOVIE IN HAI WAHA PE SAB JAGA PE IS KO COMING SOON LIKHO YEH MAIN PRODUCT LAUNCH KE BAAD
 *  YANI APRIL YA MAY 2027 MAIN BANYE GA ... YEH MANAGED MOVE IN KA KE UPER CURSOR JAYE GA BLOCK KA NISHAN AYE GA ...
 *  ANEXOCHAT PE BHI COMING SOON LIKHO AUR HER BUSINESS PACKAGE PE COMING SOON LIKHO AUR LANDING PAGE PE BHI LIKHO".
 *
 * Two products are parked until after the awam launch: Managed Move-In and ANEXOChat. Every customer surface that
 * names them shows the words "Coming soon", a blocked cursor (cursor-not-allowed) and no working button, link or
 * checkout. Their code stays intact; only the door is closed. Nothing here touches the founder side or the Hub.
 */

export const COMING_SOON = "Coming soon";

/** The parked products. A product comes back only on his word (the switch is this list). */
export const PARKED_PRODUCTS = ["managed_move_in", "anexochat"] as const;
export type ParkedProduct = (typeof PARKED_PRODUCTS)[number];

export function isParked(p: string): p is ParkedProduct {
  return (PARKED_PRODUCTS as readonly string[]).includes(p);
}

/** Public and app paths whose working buttons are closed while the product is parked. */
export const PARKED_PATHS: Record<ParkedProduct, readonly string[]> = {
  managed_move_in: ["/move-in", "/migration", "/app/movein", "/app/import"],
  anexochat: ["/anexochat", "/anexovideocall", "/app/chat"],
};

export function parkedFor(path: string): ParkedProduct | null {
  for (const p of PARKED_PRODUCTS) {
    if (PARKED_PATHS[p].some((x) => path === x || path.startsWith(x + "/"))) return p;
  }
  return null;
}

/** The plain sentence shown on a parked page. No date is promised to a customer. */
export const PARKED_WORDS: Record<ParkedProduct, { title: string; body: string }> = {
  managed_move_in: {
    title: "Managed Migration to Anexomail is coming soon",
    body: "We are finishing this service. It cannot be booked yet, and nothing is charged for it.",
  },
  anexochat: {
    title: "ANEXOChat is coming soon",
    body: "Company chat and video calls are being finished. They are not part of any plan yet.",
  },
};

/**
 * A plan card line that belongs to a parked product. It is marked with "~ " so the feature list draws it muted,
 * with a blocked cursor and the words Coming soon, instead of a tick. A heading for such a group is "#~ ".
 */
export const SOON_LINE_MARK = "~ ";
export const SOON_HEADING_MARK = "#~ ";

export function soonLine(text: string): string {
  return SOON_LINE_MARK + text;
}
export function soonHeading(text: string): string {
  return SOON_HEADING_MARK + text;
}
export function isSoonLine(f: string): boolean {
  return f.startsWith(SOON_LINE_MARK);
}
export function isSoonHeading(f: string): boolean {
  return f.startsWith(SOON_HEADING_MARK);
}
export function soonText(f: string): string {
  if (isSoonHeading(f)) return f.slice(SOON_HEADING_MARK.length);
  if (isSoonLine(f)) return f.slice(SOON_LINE_MARK.length);
  return f;
}

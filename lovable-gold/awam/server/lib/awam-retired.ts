// K11.3.E (his 29 Dec 2026 02:18 word, "AB K11.3.E ek hi baar mein SHURU KERO"): the customer site asks only the Rust engine (WebTransport primary, HTTP/3 fallback).
// So the old server is CLOSED BY DEFAULT: every /api address answers 410 before any old code runs, except the few named in KEPT. A new or forgotten old address is closed by
// itself; opening one again means adding it here, and the gate refuses that. The old bodies stay in their route files and in lovable-gold.
import type { Request, Response, NextFunction } from "express";

/** Path after /api, lower case. Why each one stays:
 *  health = the server's own health look; leo, ai, knowledge, integrations/leo-actions = the separate AI product; founder = the founder's pages, behind their own gate;
 *  public/polar and public/billing/sync = the payment company's messages and the minute job (never touched); the three sweeps and internal = timed jobs with their own secret. */
export const KEPT: readonly RegExp[] = [
  /^\/health\/?$/,
  /^\/(?:leo|ai|knowledge|founder|internal)(?:\/|$)/,
  /^\/integrations\/leo-actions(?:\/|$)/,
  /^\/public\/polar\/[a-z]+\/?$/,
  /^\/public\/billing\/sync\/?$/,
  /^\/public\/(?:trial|movein|glitch)\/sweep\/?$/,
];

export function keptOnOldServer(path: string): boolean {
  // Express matches without looking at upper or lower case, so the list is read the same way. An encoded, doubled or climbing path is never a kept one.
  if (!path.startsWith("/") || /%|\\|\/\/|\/\.{1,2}(?:\/|$)/.test(path)) return false;
  return KEPT.some((r) => r.test(path.toLowerCase()));
}

export function awamRetired(req: Request, res: Response, next: NextFunction) {
  if (keptOnOldServer(req.path)) return next();
  res.setHeader("cache-control", "no-store");
  return res.status(410).json({ error: "moved_to_rust", message: "This address is closed. The Anexomail engine answers now." });
}

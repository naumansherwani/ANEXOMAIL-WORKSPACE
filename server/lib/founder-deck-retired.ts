// K11.3.C C-3 (28 Dec 2026, his 07:23 word): the 30 founder doors that ran here are answered by the founder's own Rust engine (SQL E288).
// The old bodies stay in their route files and in lovable-gold; this layer answers first, so none of them can run again. Same closed list as the founder engine and E288 carry.
import type { Request, Response, NextFunction } from "express";

export const FOUNDER_DECK_RETIRED: ReadonlyArray<readonly [string, RegExp]> = [
  ["GET", /^\/(admin\/overview|ai\/credits\/overview|support\/replies|crm\/state|overview|mailboxes|ai-agents|ai-mail|glitch\/health|org\/state|org\/list|perf\/overview|revenue\/overview|storage\/volumes)\/?$/],
  ["POST", /^\/(support\/replies\/[^/]+\/replied|movein\/(transition|schedule|mailbox|dns|runbook|exception|arm|rollback|invoice)|crm\/toggle|org\/kill-switch|org\/impersonate|mailboxes\/provision|ai-mail\/approve|storage\/volume)\/?$/],
];

export function founderDeckRetired(req: Request, res: Response, next: NextFunction) {
  // Express matches a route without looking at upper or lower case and runs a GET route for HEAD, so the closed list is read the same way (a hacker's /Overview must not slip past).
  let path = req.path;
  try { path = decodeURIComponent(path); } catch { return res.status(400).json({ error: "bad_path" }); }
  path = path.toLowerCase().replace(/\/{2,}/g, "/");
  const method = req.method === "HEAD" ? "GET" : req.method;
  if (FOUNDER_DECK_RETIRED.some(([m, re]) => m === method && re.test(path))) {
    return res.status(410).json({ error: "moved_to_founder_engine", message: "This founder door is answered by the founder workspace engine." });
  }
  next();
}

// RESOLUTION HUB (awam P7 K11.1 LV-13, 26 Dec 2026): the attachment key copy card of the Security Vault, pure part. Source = the approved demo v2 (HUB-KEY-COPY-CARD-DEMO-V2-APPROVED-PRESERVE-26DEC.html), word for word.
// Input = the body the browser kernel VERIFIED (kernel/src/keycopy.rs: Ed25519 AND ml_dsa_65 over the same bytes, SHA-256 AND SHA-512, the RFC 9162 growth proof). Nothing here is a sample: every number is read from that body.
// Fail closed: anything that is not exactly the agreed shape is null and the card says "Data unavailable". Zero is data. Counts and states only: never a key, an address or a file name.
export type Outcome = "attention" | "watch" | "healthy" | "not_ready";
export type Level = "info" | "high" | "critical";
export type Signal = { key: string; source: "alert" | "derived"; level: Level; sort: number; label: string; runbook: string };
export type BenchState = "live" | "engine" | "card" | "broken";
export type Bench = { id: string; what: string; bitcoin: string; source: string; ours: string; state: BenchState };
export type Checkpoint = { size: number; root256: string; mark: string };
export type Card = {
  outcome: Outcome; reasons: string[]; asOf: string; copy: boolean; machine: boolean; vault: boolean; ledgerOk: boolean; lines: number; checkAge: number | null; checkLate: number; testAge: number | null; rotateIn: number | null;
  readsLeft: number; readsPerDay: number; hold: number | null; onHold: boolean; alertsOpen: number; open: Signal[]; mismatch: boolean; days: { day: string; opened: number }[]; checkpoint: Checkpoint; bench: Bench[]; provedFrom: number; text: string; sha256: string; sha512: string; answeredAt: number;
};
export type Past = { outcome: Outcome; reasons: string[]; asOf: string; size: number; mark: string };
export type View<T> = { state: "verified"; v: T } | { state: "refused"; why: string } | { state: "unavailable" } | { state: "locked" };

/** The 17 signals of the database registry (AD84 cp.attach_vault_signal84), in its order; a test keeps this list equal to that SQL. */
export const SIGNALS: readonly Signal[] = [
  { key: "vault.missing", source: "alert", level: "critical", sort: 10, label: "Supabase Vault is not reachable", runbook: "Check the Supabase project; the engine retries by itself; no key leaves the server meanwhile." },
  { key: "copy.missing", source: "alert", level: "critical", sort: 20, label: "No proven sealed copy of the vault key", runbook: "The engine makes the copy by itself on its next round; watch for copy.proven in the ledger." },
  { key: "copy.mismatch", source: "alert", level: "critical", sort: 30, label: "The copy on the Storage Box is not the recorded one", runbook: "The engine writes a new version and proves it; the old Vault secret goes only after the new copy is proven." },
  { key: "test.failed", source: "alert", level: "critical", sort: 40, label: "The monthly open test failed", runbook: "The lock key did not open the copy in memory; the engine writes a new version." },
  { key: "reads.limit", source: "alert", level: "critical", sort: 50, label: "Too many lock key reads in 24 hours", runbook: "Reads stop until the window passes; look at the ledger lines read.recovery and read.test." },
  { key: "check.late", source: "alert", level: "high", sort: 60, label: "The daily hash check is late", runbook: "The engine machine has not proved itself; look at the server and the engine journal." },
  { key: "test.late", source: "alert", level: "high", sort: 70, label: "The monthly open test is late", runbook: "The engine runs it on its next round; if it stays late, look at the engine journal." },
  { key: "machine.enrolled", source: "alert", level: "high", sort: 80, label: "A new engine machine was enrolled", runbook: "Expected only after the old server died; it becomes usable after the silent hours and the hold." },
  { key: "machine.refused", source: "alert", level: "critical", sort: 45, label: "An engine machine or a proof was refused", runbook: "Someone tried a second machine or a wrong proof; the old machine stays the only one." },
  { key: "vault.read", source: "alert", level: "info", sort: 100, label: "The lock key was read", runbook: "Monthly test (info) or automatic recovery (high); every read is one ledger line." },
  { key: "rotate.due", source: "alert", level: "info", sort: 110, label: "The lock key is due for rotation", runbook: "The engine writes a new version; the old one is retired after the new copy is proven." },
  { key: "ledger.broken", source: "derived", level: "critical", sort: 15, label: "The key copy ledger does not verify", runbook: "A line of the E281 ledger was changed outside its door; keep the database as it is and compare the heads with the last known good heads." },
  { key: "switch.mismatch", source: "derived", level: "critical", sort: 25, label: "The sealer switch and the copy disagree", runbook: "The E279 key-copy switch says confirmed while no proven copy exists, or the other way round; the engine proves a copy again before any sealing." },
  { key: "check.overdue", source: "derived", level: "high", sort: 65, label: "The daily hash check is overdue now", runbook: "Computed from the last check line; the engine opens check.late on its next round; look at the engine journal if it stays." },
  { key: "test.overdue", source: "derived", level: "high", sort: 75, label: "The monthly open test is overdue now", runbook: "Computed from the last test line; the engine opens test.late on its next round." },
  { key: "hold.active", source: "derived", level: "info", sort: 85, label: "A new engine machine is waiting out its hold", runbook: "Normal after a new machine; it can read the lock key only after the silent hours and the hold have passed." },
  { key: "rotate.overdue", source: "derived", level: "info", sort: 115, label: "Rotation of the lock key is overdue now", runbook: "Computed from the date the copy was proven; the engine opens rotate.due and writes a new version." },
];
export const WORD: Record<Outcome, string> = { not_ready: "Not ready", healthy: "Healthy", watch: "Watch", attention: "Needs attention" };
export const HEALTHY_REASON = "Copy proven, checked today, tested this month.";
/** The words on the state chips of the benchmark. "Live" is shown only when the database probe is true now; "In this card" is what the kernel proves at every look. */
export const BENCH_WORD: Record<BenchState, string> = { live: "Live", engine: "After LV-14", card: "In this card", broken: "Not true now" };
export const TITLE = "Attachment key copy";
export const SIGNALS_NOTE = "17 signals from the database registry: 11 that the key copy itself opens and 6 that the Hub works out. Signals that are on come first; open one to see what to do.";
export const LOOKBACK_NOTE = "What this card would have shown at an earlier time, rebuilt from the append-only ledger (up to 400 days back).";
export const LOOKBACK_LIMIT = "The Vault reach and a machine hold have no history, so they are shown as they are now.";
export const CHECK_NOTE = "The database sends this answer with its SHA-256 and SHA-512. The first button works both out again in this browser. Turn on Change one letter to see a changed answer get caught. The second button gives the ledger head number to compare on a second channel, so a changed screen cannot fool you (the lesson of the 2025 Bybit theft).";
export const MATCH = "Both fingerprints match.";
export const CAUGHT = "Changed answer caught: the fingerprints do not match. The Hub shows Data unavailable.";
export const secondChannel = (c: Checkpoint): { head: string; how: string; wrong: string } => ({
  head: `Ledger head ${c.size} on this card, mark ${c.mark}.`,
  how: "Run the key copy look line on your server: it reads the database directly, not through this screen, and must show the same number and the same mark.",
  wrong: "If they show another number, this screen was changed: do nothing it asks and call the Chairman's second device.",
});
export const LIMITS: readonly string[] = [
  "Someone who holds both your Supabase project and your Storage Box together could rebuild the key. Step (a) of LV-12 (doors on a direct connection) and step (b) (Supabase address restriction to your server) shrink this to a person who has broken into your server.",
  "If the Supabase project itself were deleted, the lock key would go with it; the server key still opens new files, and the copy is renewed from it.",
  "Server and Storage Box are both Hetzner; Supabase is the second provider. Two providers, three places.",
  "The daily check and the monthly test start with the engine half (LV-14). Until then the card says Not ready.",
];
export const BENCH_TITLE = "Compared with Bitcoin key custody";
export const BENCH_NOTE = "Each line names what Bitcoin key custody does today, with the page it comes from, what this key copy does, and whether that part is live now. A line marked Live is checked by the commit gate against the real code; nothing here is a claim the code does not back.";
export const BENCH_FOOT = "Live = in your database now (E281, AD84), looked at again at every answer. After LV-14 = the engine half that makes and checks the copy. In this card = your browser proves it each time this card opens.";
/** Plain words for every refusal of the kernel; an unknown word is not trusted either. */
export const REFUSED: Record<string, string> = {
  record_shrank: "Do not trust this card. The ledger has fewer lines than the last time you looked.",
  record_rewritten: "Do not trust this card. The ledger you saw last time is not the beginning of this one: an old line was changed.",
  stale: "Your device clock looks wrong. Set the time automatically and try again.",
  signature_ed25519: "Do not trust this card. The answer was not signed by the Hub's own key.",
  signature_ml_dsa_65: "Do not trust this card. The post-quantum signature of the answer is missing or wrong.",
  no_post_quantum_key: "This browser has not yet seen the Hub's post-quantum key, so the card is not shown.",
  fingerprint: "Do not trust this card. The answer is not the text the database fingerprinted.",
};
export const REFUSED_HELP = "Nothing from the answer is shown. A database restored from a backup can cause this too: check the number on your server first, then start again from the ledger of now.";
export const UNTRUSTED = "The answer could not be verified in this browser, so nothing is shown.";

const rec = (x: unknown): Record<string, unknown> | null => (x && typeof x === "object" && !Array.isArray(x) ? (x as Record<string, unknown>) : null);
const nat = (x: unknown): x is number => typeof x === "number" && Number.isInteger(x) && x >= 0 && x <= 999_999_999;
/** A true Unix time in seconds. Today is about 1.8 billion: the 999,999,999 cap of nat refused every real answer (seen live 26 Dec 2026), so a time has its own rule. */
const epoch = (x: unknown): x is number => typeof x === "number" && Number.isInteger(x) && x > 1_600_000_000 && x < 10_000_000_000;
const num = (x: unknown): x is number => typeof x === "number" && Number.isFinite(x) && x >= 0;
const str = (x: unknown, max = 600): x is string => typeof x === "string" && x.length > 0 && x.length <= max;
const isOutcome = (x: unknown): x is Outcome => typeof x === "string" && x in WORD;
const isLevel = (x: unknown): x is Level => x === "info" || x === "high" || x === "critical";
const words = (x: unknown): string[] | null => (Array.isArray(x) && x.every((s) => str(s)) ? (x as string[]) : null);
function checkpoint(x: unknown): Checkpoint | null {
  const c = rec(x); return c && nat(c.size) && typeof c.root256 === "string" && /^[0-9a-f]{64}$/.test(c.root256) && typeof c.mark === "string" && /^[0-9A-F]{4}( [0-9A-F]{4}){3}$/.test(c.mark) ? { size: c.size, root256: c.root256, mark: c.mark } : null;
}
/** The kernel answer of the card, read into exactly what the card draws. */
export function parseCard(raw: unknown): View<Card> {
  const k = rec(raw); if (!k) return { state: "unavailable" };
  if (k.state === "refused" && str(k.why, 40)) return { state: "refused", why: k.why };
  const b = rec(k.body), c = rec(b?.card), ce = rec(c?.census), cl = rec(c?.clocks), bu = rec(c?.budget), ho = rec(c?.hold), le = rec(c?.ledger), al = rec(b?.alerts), ck = checkpoint(b?.checkpoint), reasons = words(c?.reasons);
  if (k.state !== "verified" || !b || !c || !ce || !cl || !bu || !ho || !le || !al || !ck || !reasons || !isOutcome(c.outcome) || !str(c.as_of, 60) || !str(k.text, 131072) || !str(k.sha256, 64) || !str(k.sha512, 128) || !epoch(k.answered_at) || !nat(k.proved_from)) return { state: "unavailable" };
  if (![ce.copy_current, ce.machine_live, ce.vault_present, le.ok, ho.on_hold].every((x) => typeof x === "boolean") || !nat(ce.alerts_open) || !nat(bu.reads_left) || !nat(bu.reads_per_day) || !num(cl.rotate_after_days) || !num(cl.check_late_after_hours)) return { state: "unavailable" };
  const age = (x: unknown): number | null | undefined => (x === null ? null : num(x) ? x : undefined);
  const checkAge = age(cl.check_age_hours), testAge = age(cl.test_age_days), copyAge = age(cl.copy_age_days), hold = ho.usable_in_minutes === null ? null : nat(ho.usable_in_minutes) ? ho.usable_in_minutes : undefined;
  if (checkAge === undefined || testAge === undefined || copyAge === undefined || hold === undefined || !Array.isArray(c.signals) || !Array.isArray(al.rows) || !Array.isArray(b.benchmark) || b.benchmark.length < 19) return { state: "unavailable" };
  const open: Signal[] = [];
  for (const x of c.signals) { const s = rec(x); if (!s || !str(s.key, 40) || !str(s.label, 200) || !str(s.runbook) || !isLevel(s.level)) return { state: "unavailable" }; open.push({ key: s.key, source: s.source === "derived" ? "derived" : "alert", level: s.level, sort: SIGNALS.find((r) => r.key === s.key)?.sort ?? 1, label: s.label, runbook: s.runbook }); }
  const per = new Map<string, number>();
  for (const x of al.rows) { const r = rec(x); if (!r || typeof r.day !== "string" || !/^\d{4}-\d{2}-\d{2}$/.test(r.day) || !nat(r.opened)) return { state: "unavailable" }; per.set(r.day, (per.get(r.day) ?? 0) + r.opened); }
  const end = Date.UTC(Number(c.as_of.slice(0, 4)), Number(c.as_of.slice(5, 7)) - 1, Number(c.as_of.slice(8, 10))); if (!Number.isFinite(end)) return { state: "unavailable" };
  const days = Array.from({ length: 31 }, (_, i) => new Date(end - (30 - i) * 864e5).toISOString().slice(0, 10)).map((day) => ({ day, opened: per.get(day) ?? 0 }));
  const bench: Bench[] = [];
  for (const x of b.benchmark) { const r = rec(x); if (!r || !str(r.id, 6) || !str(r.what) || !str(r.bitcoin) || !str(r.ours) || !str(r.source) || !r.source.startsWith("https://") || typeof r.state !== "string" || !(r.state in BENCH_WORD)) return { state: "unavailable" }; bench.push({ id: r.id, what: r.what, bitcoin: r.bitcoin, source: r.source, ours: r.ours, state: r.state as BenchState }); }
  return { state: "verified", v: {
    outcome: c.outcome, reasons, asOf: c.as_of, copy: ce.copy_current as boolean, machine: ce.machine_live as boolean, vault: ce.vault_present as boolean, ledgerOk: le.ok as boolean, lines: ck.size, checkAge, checkLate: cl.check_late_after_hours, testAge,
    rotateIn: copyAge === null ? null : Math.max(0, Math.ceil(cl.rotate_after_days - copyAge)), readsLeft: bu.reads_left, readsPerDay: bu.reads_per_day, hold, onHold: ho.on_hold as boolean, alertsOpen: ce.alerts_open, open, mismatch: open.some((s) => s.key === "copy.mismatch"),
    days, checkpoint: ck, bench, provedFrom: k.proved_from, text: k.text, sha256: k.sha256, sha512: k.sha512, answeredAt: k.answered_at } };
}
export function parsePast(raw: unknown): View<Past> {
  const k = rec(raw); if (!k) return { state: "unavailable" };
  if (k.state === "refused" && str(k.why, 40)) return { state: "refused", why: k.why };
  const b = rec(k.body), p = rec(b?.past), t = checkpoint(b?.then), reasons = words(p?.reasons);
  return k.state === "verified" && p && t && reasons && isOutcome(p.outcome) && str(p.as_of, 60) ? { state: "verified", v: { outcome: p.outcome, reasons, asOf: p.as_of, size: t.size, mark: t.mark } } : { state: "unavailable" };
}
/** All signals: the ones that are on first, then the registry order. An alert the registry does not know is on the list too. */
export function signalList(open: Signal[]): (Signal & { on: boolean })[] {
  const on = new Map(open.map((s) => [s.key, s])); const known = SIGNALS.map((s) => ({ ...(on.get(s.key) ?? s), sort: s.sort, on: on.has(s.key) })); const extra = open.filter((s) => !SIGNALS.some((r) => r.key === s.key)).map((s) => ({ ...s, on: true }));
  return [...extra, ...known].sort((a, b) => Number(b.on) - Number(a.on) || a.sort - b.sort);
}
export function hrs(h: number | null): string { return h === null ? "Not yet" : h < 1 ? "Less than 1 h ago" : h < 24 ? `${Math.floor(h)} h ago` : `${Math.round(h / 24)} days ago`; }
export function daysAgo(d: number | null): string { return d === null ? "Not yet" : d < 1 ? "Today" : `${Math.floor(d)} days ago`; }
export type Place = { name: string; tone: "ok" | "bad" | ""; state: string; what: string; why: string };
/** The three places with plain reasons; each state is only what the database really knows. */
export function places(c: Card): Place[] {
  const fresh = c.checkAge !== null && c.checkAge <= c.checkLate;
  return [
    { name: "Server", tone: c.copy ? "ok" : "", state: c.copy ? "Present, the copy was made from it" : "Waits for the first copy", what: "Vault key on the Hetzner server", why: "Only the engine reads it." },
    { name: "Storage Box", tone: c.mismatch ? "bad" : c.copy ? "ok" : "", state: c.mismatch ? "Does not match the record" : !c.copy ? "No copy yet" : fresh ? "Matches SHA-256 and SHA-512" : "Proven, the daily check is due", what: "Sealed copy (AES-256-GCM)", why: "Useless alone: it needs the lock." },
    { name: "Supabase Vault", tone: c.vault ? "ok" : "bad", state: c.vault ? "Reachable" : "Not reachable", what: "Lock key only", why: "Read only through one logged door." },
  ];
}
export type Tile = { name: string; value: string; bar?: number };
export function tiles(c: Card): Tile[] {
  return [
    { name: "Daily hash check", value: hrs(c.checkAge) }, { name: "Monthly open test", value: daysAgo(c.testAge) }, { name: "Lock key renewal", value: c.rotateIn === null ? "Not set" : c.rotateIn === 0 ? "Due now" : `in ${c.rotateIn} days` },
    { name: "Reads left today", value: `${c.readsLeft} of ${c.readsPerDay}`, bar: c.readsPerDay > 0 ? Math.min(1, c.readsLeft / c.readsPerDay) : 0 }, { name: "New machine hold", value: c.onHold ? (c.hold === null ? "Waiting" : `${c.hold} min left`) : "None" },
    { name: "Ledger", value: c.ledgerOk ? "Verifies" : "Broken" }, { name: "Engine machine", value: c.machine ? "One live" : "None yet" }, { name: "Alerts open", value: String(c.alertsOpen) },
  ];
}
export const reasonLine = (c: { outcome: Outcome; reasons: string[] }): string => (c.outcome === "healthy" ? HEALTHY_REASON : c.reasons.join(" "));
/** What the growth proof said, in plain words. */
export function grewLine(c: Card): string {
  return c.provedFrom === 0 ? `This browser now remembers line ${c.lines}. Next time it demands proof that the ledger only grew.` : c.provedFrom === c.lines ? `The same ledger as the last time you looked: ${c.lines} lines, unchanged.` : `The ledger only grew: from ${c.provedFrom} to ${c.lines} lines, and no old line was changed.`;
}
/** Pakistan time with its name, never the clock of the browser's own zone. */
export function pkt(ms: number): string { return `${new Date(ms).toLocaleString("en-GB", { timeZone: "Asia/Karachi", day: "numeric", month: "short", hour: "2-digit", minute: "2-digit" })} PKT`; }
/** One letter of the answer changed, for the Change one letter switch. */
export const tampered = (t: string): string => t.replace("ad85", "ad86");
/** The last ledger head this browser verified; anything else in storage counts as nothing seen. */
export function parseHead(s: string | null): { size: number; root256: string } | null { try { const h = rec(JSON.parse(s ?? "")); return h && nat(h.size) && h.size > 0 && typeof h.root256 === "string" && /^[0-9a-f]{64}$/.test(h.root256) ? { size: h.size, root256: h.root256 } : null; } catch { return null; } }

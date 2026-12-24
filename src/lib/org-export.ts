import { rpc } from "@/lib/rpc";

const API_BASE = (import.meta.env["VITE_API_URL"] as string | undefined)?.replace(/\/$/, "") ?? "";

/**
 * P7.2 AW-DX (SQL E277): one-click company export, owner only, Business and above.
 * 1) org.export.ticket: a signed answer (org. area: Ed25519 AND ML-DSA-65 plus HMAC, checked by the browser WASM kernel),
 *    road WebTransport primary, HTTP/3 fallback; it gives a one-use ticket that lives 10 minutes.
 * 2) the browser opens GET /rpc/org.export.download?t=<ticket>: a ZIP of every row (no 5000 cut), manifest.json with SHA-256 and
 *    SHA-512 per file, receipt.json signed Ed25519 AND ML-DSA-65. No Bearer token travels in the address, only the one-use ticket.
 * The old Bun /api/org/export is retired (410); its Lovable copy stays in lovable-gold as the archive.
 */
type Ticket = { job: string; ticket: string; expires_in_s: number; download: string };

export async function downloadOrgExport(): Promise<void> {
  const t = await rpc<Ticket>("org.export.ticket", {});
  if (!t || typeof t.ticket !== "string" || !/^[0-9a-f]{64}$/.test(t.ticket)) throw new Error("export_failed_ticket");
  const a = document.createElement("a");
  a.href = `${API_BASE}/rpc/org.export.download?t=${t.ticket}`;
  a.rel = "noopener";
  document.body.appendChild(a);
  a.click();
  a.remove();
}

/** Human sentence for an export failure code. */
export const exportErrorText = (e: unknown): string => {
  const m = e instanceof Error ? e.message : "";
  if (m.includes("owner_only")) return "Only the company owner can export all company data.";
  if (m.includes("plan_refused")) return "Full company export is part of Business and above.";
  if (m.includes("too_many_exports")) return "Too many exports in a short time. Please try again in an hour.";
  if (m === "no_org" || m.includes("no_workspace")) return "This account has no workspace to export yet.";
  return "The export could not be made right now. Please try again.";
};

// Empty folder of the founder mailbox (his 27 Dec 2026 10:18 word): no "Your inbox is ready" card, no address card.
// When the database answers no mail for a folder, the folder simply says it is empty, with the founder's own 3D crystal.
// Founder code only; awam has its own empty-folder scene and nothing is shared with it.
import { ALL_FOLDERS, nameOf, type FolderKey } from "./mail_folders_pure";

/** The two plain lines under the crystal. Only shown when the server's list answer for this folder held 0 messages. */
export function emptyCopy(k: FolderKey): { title: string; line: string } {
  const title = `${nameOf(k)} is empty`;
  const line: Record<FolderKey, string> = {
    inbox: "No mail is in your Inbox right now.",
    starred: "No starred mail yet.",
    snoozed: "No snoozed mail.",
    sent: "No sent mail yet.",
    drafts: "No drafts saved.",
    important: "No mail marked important.",
    scheduled: "No mail is waiting to be sent.",
    all: "No mail in your mailbox yet.",
    spam: "No spam. Nothing here.",
    trash: "Trash is clear.",
    reports: "No automatic reports yet.",
    quarantine: "Nothing is held in Quarantine.",
    vault: "Nothing is kept in the Vault yet.",
  };
  return { title, line: line[k] };
}

/** The folder's own colour from the approved founder palette; unknown = Inbox blue. */
export function emptyTint(k: FolderKey): string { return ALL_FOLDERS.find((f) => f.key === k)?.tint ?? "#5aa9f0"; }

/** "#rrggbb" to three numbers 0..1, refusing anything else (falls back to Inbox blue). */
export function rgb01(hex: string): [number, number, number] {
  const m = /^#([0-9a-f]{6})$/i.exec(hex); const h = m ? m[1] : "5aa9f0";
  return [0, 2, 4].map((i) => parseInt(h.slice(i, i + 2), 16) / 255) as [number, number, number];
}

/** Points of the orbit ring: n points on a tilted ring, every point exactly on radius r (no random, so every look is the same). */
export function ringPoints(n: number, r: number, tilt: number): number[] {
  const out: number[] = [];
  for (let i = 0; i < n; i++) { const a = (i / n) * Math.PI * 2; const y = Math.sin(a) * r * Math.sin(tilt); out.push(Math.cos(a) * r, y, Math.sin(a) * r * Math.cos(tilt)); }
  return out;
}

/** Which painter runs: WebGPU first, then WebGL2, then the still CSS crystal. Reduced motion paints one still frame. */
export type Painter = "webgpu" | "webgl" | "css";
export function pickPainter(o: { gpu: boolean; webgl2: boolean }): Painter { return o.gpu ? "webgpu" : o.webgl2 ? "webgl" : "css"; }

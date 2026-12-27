// The familiar mail signs, the founder's own drawings on a 24 grid (copied from his approved look of 27 Dec 2026, never shared with another side). Reports has its own two-layer coloured sign.
import { useId } from "react";
import type { FolderKey } from "./mail_folders_pure";
const S: Record<Exclude<FolderKey, "reports">, string[]> = {
  inbox: ["M6 3.5h12A2.5 2.5 0 0 1 20.5 6v12a2.5 2.5 0 0 1-2.5 2.5H6A2.5 2.5 0 0 1 3.5 18V6A2.5 2.5 0 0 1 6 3.5z", "M3.5 13.5H8a4 4 0 0 0 8 0h4.5"],
  starred: ["M12 3.5l2.6 5.6 6.1.7-4.5 4.2 1.2 6L12 17l-5.4 3 1.2-6-4.5-4.2 6.1-.7z"],
  snoozed: ["M12 3.25a8.75 8.75 0 1 0 0 17.5 8.75 8.75 0 0 0 0-17.5z", "M12 7v5.2l3.4 2.1"],
  sent: ["M4 5.5l16 6.5-16 6.5v-5l8-1.5-8-1.5z"],
  drafts: ["M7 3h6.5L19 8.5V19a2 2 0 0 1-2 2H7a2 2 0 0 1-2-2V5a2 2 0 0 1 2-2z", "M13.2 3.2v5.6h5.6"],
  important: ["M4 5.5h10.6a2 2 0 0 1 1.6.8l4.3 5.7-4.3 5.7a2 2 0 0 1-1.6.8H4l4.6-6.5z"],
  scheduled: ["M9.6 15.4L3.5 18V4.5l14.6 6M3.5 13l6.4-1.7-6.4-1.8", "M17 12.4a4.6 4.6 0 1 0 0 9.2 4.6 4.6 0 0 0 0-9.2z", "M17 14.6V17l1.6 1.1"],
  all: ["M8.3 4h10.9A1.8 1.8 0 0 1 21 5.8v7.9a1.8 1.8 0 0 1-1.8 1.8H8.3a1.8 1.8 0 0 1-1.8-1.8V5.8A1.8 1.8 0 0 1 8.3 4z", "M6.8 5.6l7 4.8 6.9-4.8", "M3 8v9.5a2 2 0 0 0 2 2h12.5"],
  spam: ["M8.4 3.5h7.2l4.9 4.9v7.2l-4.9 4.9H8.4l-4.9-4.9V8.4z", "M12 7.6v5M12 16.2v.1"],
  trash: ["M4 6.2h16M9 6V3.8h6V6M6 6.4V19a2 2 0 0 0 2 2h8a2 2 0 0 0 2-2V6.4", "M10 10.2v6.6M14 10.2v6.6"],
  quarantine: ["M12 3.5l7.5 2.7v5.6c0 4.3-3 7.6-7.5 8.7-4.5-1.1-7.5-4.4-7.5-8.7V6.2z", "M9 12l2.2 2.2L15.2 10"],
  vault: ["M5 4.5h14a1 1 0 0 1 1 1v13a1 1 0 0 1-1 1H5a1 1 0 0 1-1-1v-13a1 1 0 0 1 1-1z", "M12 8.5a3.5 3.5 0 1 0 0 7 3.5 3.5 0 0 0 0-7zM15.5 12H18"],
};
export function FolderSign({ k, s = 20, fill = false }: { k: FolderKey; s?: number; fill?: boolean }) {
  if (k === "reports") return <ReportsSign s={s + 2} />;
  return <svg className="mbx-sign" width={s} height={s} viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="1.7" strokeLinecap="round" strokeLinejoin="round" aria-hidden="true">{S[k].map((d, i) => <path key={d} d={d} fill={fill && i === 0 ? "currentColor" : undefined} />)}</svg>;
}
export function ReportsSign({ s = 22 }: { s?: number }) {
  const u = useId().replace(/[^a-zA-Z0-9]/g, "");
  return (
    <svg className="mbx-sign" width={s} height={s} viewBox="0 0 24 24" aria-hidden="true">
      <defs><linearGradient id={`${u}a`} x1="0" y1="0" x2="1" y2="1"><stop offset="0" stopColor="#5aa9f0" /><stop offset="1" stopColor="#6d5bd0" /></linearGradient><linearGradient id={`${u}b`} x1="0" y1="0" x2="0" y2="1"><stop offset="0" stopColor="#4a3a9a" /><stop offset="1" stopColor="#2c4f93" /></linearGradient></defs>
      <rect x="6.5" y="1.5" width="14.5" height="18" rx="4" fill={`url(#${u}b)`} /><rect x="2.5" y="4" width="15.5" height="18.5" rx="4.2" fill={`url(#${u}a)`} />
      <rect x="5.6" y="14.6" width="2.5" height="4.6" rx="1.25" fill="#fff" fillOpacity=".75" /><rect x="9.1" y="11.8" width="2.5" height="7.4" rx="1.25" fill="#fff" fillOpacity=".88" /><rect x="12.6" y="8.8" width="2.5" height="10.4" rx="1.25" fill="#fff" /><circle cx="6.9" cy="9.2" r="1.7" fill="#3ccf91" />
    </svg>
  );
}

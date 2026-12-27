/**
 * Mail folder signs, AWAM only (his 27 Dec 2026 06:02 word: "AWAM KO BHI YEHI SIGNS KO DO ... SIRF YEH ICONS").
 * One sign per folder, the way people already know them: tray, star, clock, paper plane, page, bag, arrow mark,
 * plane with a clock, stacked letters, stop sign, bin. Our own drawings on a 24 grid; the folder's colours stay where they were.
 * The founder mailbox has its own copy; nothing here is imported from it or by it.
 */
import type { ReactNode } from "react";

import type { MailFolder } from "@/lib/ia";

const PLANE = "M4 5.5l16 6.5-16 6.5v-5l8-1.5-8-1.5z";

export const FOLDER_SIGN: Record<MailFolder, ReactNode> = {
  inbox: (
    <>
      <rect x="3.5" y="3.5" width="17" height="17" rx="2.5" />
      <path d="M3.5 13.5H8a4 4 0 0 0 8 0h4.5" />
    </>
  ),
  starred: <path d="M12 3.5l2.6 5.6 6.1.7-4.5 4.2 1.2 6L12 17l-5.4 3 1.2-6-4.5-4.2 6.1-.7z" />,
  snoozed: (
    <>
      <circle cx="12" cy="12" r="8.75" />
      <path d="M12 7v5.2l3.4 2.1" />
    </>
  ),
  sent: <path d={PLANE} />,
  drafts: (
    <>
      <path d="M7 3h6.5L19 8.5V19a2 2 0 0 1-2 2H7a2 2 0 0 1-2-2V5a2 2 0 0 1 2-2z" />
      <path d="M13.2 3.2v5.6h5.6" />
    </>
  ),
  purchases: (
    <>
      <path d="M6 8h12a1.5 1.5 0 0 1 1.5 1.5V19a2 2 0 0 1-2 2h-11a2 2 0 0 1-2-2V9.5A1.5 1.5 0 0 1 6 8z" />
      <path d="M8.5 11V7a3.5 3.5 0 0 1 7 0v4" />
    </>
  ),
  important: <path d="M4 5.5h10.6a2 2 0 0 1 1.6.8l4.3 5.7-4.3 5.7a2 2 0 0 1-1.6.8H4l4.6-6.5z" />,
  scheduled: (
    <>
      <path d="M9.6 15.4L3.5 18V4.5l14.6 6M3.5 13l6.4-1.7-6.4-1.8" />
      <circle cx="17" cy="17" r="4.6" />
      <path d="M17 14.6V17l1.6 1.1" />
    </>
  ),
  allmail: (
    <>
      <rect x="6.5" y="4" width="14.5" height="11.5" rx="1.8" />
      <path d="M6.8 5.6l7 4.8 6.9-4.8" />
      <path d="M3 8v9.5a2 2 0 0 0 2 2h12.5" />
    </>
  ),
  assigned: (
    <>
      <circle cx="9.5" cy="8" r="3.8" />
      <path d="M3 20a6.5 6.5 0 0 1 11.5-4.2" />
      <path d="M14.5 18.5l2.2 2.2 4.3-4.6" />
    </>
  ),
  waiting: (
    <>
      <path d="M6 3.5h12M6 20.5h12" />
      <path d="M7.5 3.5v3.2L12 12l4.5-5.3V3.5M7.5 20.5v-3.2L12 12l4.5 5.3v3.2" />
    </>
  ),
  archive: (
    <>
      <rect x="3.5" y="4" width="17" height="4.8" rx="1.2" />
      <path d="M5 8.8V18a2 2 0 0 0 2 2h10a2 2 0 0 0 2-2V8.8M9.8 12.8h4.4" />
    </>
  ),
  spam: (
    <>
      <path d="M8.4 3.5h7.2l4.9 4.9v7.2l-4.9 4.9H8.4l-4.9-4.9V8.4z" />
      <path d="M12 7.6v5M12 16.2v.1" />
    </>
  ),
  trash: (
    <>
      <path d="M4 6.2h16M9 6V3.8h6V6M6 6.4V19a2 2 0 0 0 2 2h8a2 2 0 0 0 2-2V6.4" />
      <path d="M10 10.2v6.6M14 10.2v6.6" />
    </>
  ),
};

export function FolderSign({ folder, className }: { folder: MailFolder; className?: string }) {
  return (
    <svg
      className={className}
      viewBox="0 0 24 24"
      width="24"
      height="24"
      fill="none"
      stroke="currentColor"
      strokeWidth="2"
      strokeLinecap="round"
      strokeLinejoin="round"
      aria-hidden="true"
      data-sign={folder}
    >
      {FOLDER_SIGN[folder]}
    </svg>
  );
}

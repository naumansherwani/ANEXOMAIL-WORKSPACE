// Plain words for an empty folder, and the bridge that reopens a saved draft (found live 23 Dec 2026 as a buyer:
// every empty folder said "New mail lands here", and a saved draft never showed in Drafts nor could be reopened).
import type { ThreadListItem } from "@/lib/mail";

export type DraftRow = ThreadListItem & { draft?: boolean; draft_to?: string; draft_body?: string };

const WORDS: Record<string, string> = {
  inbox: "New mail lands here the moment it is delivered.",
  starred: "Star a conversation to keep it here.",
  snoozed: "Snooze a conversation and it waits here until its time.",
  sent: "Mail you send appears here.",
  drafts: "Anything you start writing is saved here automatically.",
  purchases: "Receipts and orders are gathered here.",
  important: "Mail marked important is gathered here.",
  scheduled: "Mail you schedule waits here until it leaves.",
  all: "Every conversation, apart from Spam and Trash, is here.",
  assigned: "Conversations assigned to you appear here.",
  waiting: "Conversations waiting for a reply appear here.",
  archive: "Archived conversations are kept here.",
  spam: "No spam. Suspicious mail is kept here.",
  trash: "Deleted conversations wait here before they are removed.",
};

export function emptyFolderWords(folder: string): string {
  return WORDS[folder] ?? "Nothing in this folder yet.";
}

export function draftOpenProps(d: DraftRow): { initialTo: string; initialSubject: string; initialBody: string; initialDraftId: string } {
  return { initialTo: d.draft_to ?? "", initialSubject: d.subject ?? "", initialBody: d.draft_body ?? "", initialDraftId: d.id };
}

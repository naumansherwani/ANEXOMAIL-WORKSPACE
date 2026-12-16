/**
 * Calendar: what Basic sees of the four Pro tools (his 16 Dec 2026 07:29 word, the final split).
 * "Avail.", "Load", files on a meeting and the meeting aim are Pro. Basic SEES them with a lock and, on a click,
 * ONE crisp line that says what the tool changes in a meeting (never a boring upgrade pop-up).
 * Pure data and words only; who is Pro is decided in plan-surface.ts (showProCalendar).
 */
export type CalLockKey = "availability" | "load" | "files" | "aim";

export const CAL_PRO_PREVIEW: Record<CalLockKey, { label: string; title: string; line: string }> = {
  availability: {
    label: "Avail.",
    title: "Availability",
    line: "Share your free hours in one click, so people pick a time without a single email back and forth.",
  },
  load: {
    label: "Load",
    title: "Meeting load",
    line: "See how full your week really is, hour by hour, before you say yes to one more meeting.",
  },
  files: {
    label: "Files",
    title: "Files on a meeting",
    line: "Keep the documents on the meeting itself, so every guest opens the right file at the right time.",
  },
  aim: {
    label: "Aim",
    title: "Meeting aim",
    line: "Write one line of aim and mark it achieved or missed, so every meeting ends with a clear result.",
  },
};

export const CAL_PRO_KEYS: readonly CalLockKey[] = ["availability", "load", "files", "aim"];

/** The Calendar section of the Basic plan card (his 16 Dec 2026 word: a Calendar heading, then bullet points). */
export const BASIC_CALENDAR_HEADING = "Calendar";
export const BASIC_CALENDAR_LINES: readonly string[] = [
  "Month, week, day and agenda views",
  "New meetings with time, guests, place and repeat",
  "Find a time for everyone",
  "1 public booking link",
  "Live clock, world clocks, globe and 12h / 24h",
  "Import and export, and see your Google and Outlook calendars",
  "Guest replies and resend an invite",
  "Every guest's own local time",
  "Reminders and travel time",
];

/** A heading inside a plan feature list is marked with this prefix (PlanFeatureList renders it as a heading, not a tick). */
export const PLAN_HEADING_MARK = "# ";
export function planHeading(text: string): string {
  return PLAN_HEADING_MARK + text;
}
export function isPlanHeading(feature: string): boolean {
  return feature.startsWith(PLAN_HEADING_MARK);
}
export function planHeadingText(feature: string): string {
  return isPlanHeading(feature) ? feature.slice(PLAN_HEADING_MARK.length) : feature;
}

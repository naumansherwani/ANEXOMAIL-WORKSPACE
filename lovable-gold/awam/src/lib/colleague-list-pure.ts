/**
 * Colleague list (his 24 Dec 2026 07:39 word: "BUS YEH LAST KAAM HAI YEH KERO"): the pure rules of the people list on the Organisation Members page.
 * The data comes only from the signed door me.photo.team (SQL E272 account_photo_team272: only ACTIVE colleagues of the viewer's own company).
 * Every package (his 07:39 decision 1: sharp photo and designation for every package). Nothing is invented: a person with no name shows the plain word
 * "Member", a person with no designation shows nothing under the name, a person with no photo shows initials.
 */
export type Colleague = { user_id: string; name: string | null; designation: string | null; version: number; photo: boolean };

const UUID = /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/;

/** Reads the door answer strictly; anything of the wrong shape is dropped, never guessed. */
export function readColleagues(a: unknown): Colleague[] {
  const people = (a as { people?: unknown } | null)?.people;
  if (!Array.isArray(people)) return [];
  const out: Colleague[] = [];
  for (const p of people) {
    const r = p as Record<string, unknown>;
    if (typeof r?.user_id !== "string" || !UUID.test(r.user_id)) continue;
    const name = typeof r.name === "string" && r.name.trim() ? r.name.trim().slice(0, 120) : null;
    const designation = typeof r.designation === "string" && r.designation.trim() ? r.designation.trim().slice(0, 80) : null;
    const version = typeof r.version === "number" && Number.isInteger(r.version) && r.version >= 0 ? r.version : 0;
    out.push({ user_id: r.user_id, name, designation, version, photo: r.photo === true });
  }
  return out;
}

/** Two letters for the circle when there is no photo. */
export function initialsOf(name: string | null): string {
  const parts = (name ?? "").trim().split(/\s+/).filter(Boolean);
  if (!parts.length) return "M";
  const a = parts[0][0] ?? "";
  const b = parts.length > 1 ? (parts[parts.length - 1][0] ?? "") : "";
  return (a + b).toUpperCase() || "M";
}

/** Search by name or designation, case-insensitive; an empty search shows everybody. */
export function filterColleagues(list: Colleague[], q: string): Colleague[] {
  const s = q.trim().toLowerCase();
  if (!s) return list;
  return list.filter((c) => (c.name ?? "").toLowerCase().includes(s) || (c.designation ?? "").toLowerCase().includes(s));
}

export function countLine(shown: number, total: number): string {
  if (total === 0) return "No colleagues yet.";
  if (shown === total) return total === 1 ? "1 person" : `${total} people`;
  return `${shown} of ${total} people`;
}

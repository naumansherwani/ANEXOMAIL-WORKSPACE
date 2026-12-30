// His 30 Dec 2026 20:11 word: a card and the matrix carry only what was seen working live; a card only what sets us apart; never crowded; no new Coming soon.
import { expect, it } from "bun:test";

import { faults, now, type Proof, type State } from "../../docs/cursor-work/server/card-live-law";

const base: State = { cards: { pro: ["A", "~ B"] }, matrix: { Row: ["—", "Coming soon", "Included", "Included", "Included", "Included"] } };
const seen: Proof = { line: "Row", packages: ["pro"], seen: "30 Dec 2026 21:00 PKT", page: "https://anexomail.com/app/crm", what: "opened, saved and read back on the live site" };
const matrix = (cell: string): State => ({ ...base, matrix: { Row: ["—", cell, "Included", "Included", "Included", "Included"] } });

it("the site of today passes against itself", () => expect(faults(now(), now(), [])).toEqual([]));
it("Coming soon becomes Included only with a live proof for that same package", () => {
  expect(faults(base, matrix("Included"), []).length).toBe(1);
  expect(faults(base, matrix("Included"), [{ ...seen, packages: ["business"] }]).length).toBe(1);
  expect(faults(base, matrix("Included"), [{ ...seen, what: "ok" }]).length).toBe(2);
  expect(faults(base, matrix("Included"), [seen])).toEqual([]);
});
it("a card takes a new line only with proof and what sets us apart, and never grows", () => {
  const card = (l: string[]): State => ({ ...base, cards: { pro: l } });
  const p = { ...seen, line: "C" };
  expect(faults(base, card(["A", "C"]), []).length).toBe(1);
  expect(faults(base, card(["A", "C"]), [p]).length).toBe(1);
  expect(faults(base, card(["A", "C"]), [{ ...p, moat: "no other mail service signs every answer" }])).toEqual([]);
  expect(faults(base, card(["A", "~ B", "C"]), [{ ...p, moat: "no other mail service signs every answer" }]).length).toBe(1);
});
it("no new Coming soon comes in", () => {
  expect(faults(base, { ...base, cards: { pro: ["A", "~ C"] } }, []).length).toBe(1);
  expect(faults(base, { ...base, matrix: { ...base.matrix, New: ["Coming soon", "—", "—", "—", "—", "—"] } }, []).length).toBe(1);
});

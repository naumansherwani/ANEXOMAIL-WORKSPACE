/* Prints the Business Max card lines that the approved demo V4 does not name word for word (his 29 Dec 2026 07:39 word). Read only. */
import { readFileSync } from "node:fs";
import { ALL_PLAN_CARDS } from "../../../src/lib/plans";
const demo = readFileSync("docs/claude/anexomail-command-center/admin-desk/demo/AWAM-MAX-LIVING-PAGES-DEMO-V4-29DEC.html", "utf8").replaceAll("\\'", "'").replaceAll("&amp;", "&");
const card = (ALL_PLAN_CARDS as readonly { id: string; features: readonly string[] }[]).find((c) => c.id === "business_max")!;
console.log(JSON.stringify(card.features.filter((f) => !f.startsWith("#")).map((f) => f.replace(/^~ /, "")).filter((f) => !demo.includes(f))));

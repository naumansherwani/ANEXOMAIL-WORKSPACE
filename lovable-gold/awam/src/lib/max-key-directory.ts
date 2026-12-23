import { rpc } from "@/lib/rpc";

/**
 * Business Max key directory screen (his 23 Dec 2026 20:38 word: "FASILA AB TUMHAY KHUD KERNA HAI ... AUTO SYSTEM").
 * The doors are Rust (server/rust/dnsauth_glue.rs, mail.wkd.*) over the signed mail. road, the decisions are SQL E266 (wkd_publish_set266,
 * wkd_hide_set266). Every number here is read from the server; nothing is sample data. Words plain, no technology word.
 */
export type KeyDirRow = { id: string; address: string; mine: boolean; key: boolean; hidden: boolean; listed: boolean; can_change: boolean };
export type KeyDirState = {
  ok: boolean;
  manager: boolean;
  publish: boolean;
  listed: number;
  served_month: number;
  head: { ts: number; size: number } | null;
  domains: KeyDirDomain[];
  rows: KeyDirRow[];
  page: number;
  page_size: number;
  more: boolean;
  total: number;
  keyed: number;
  q: string;
};
export type KeyDirDomain = { domain: string; state: "ready" | "waiting" | "no_dns" | "not_checked"; checked_at: number };

export const fetchKeyDir = (page = 0, q = "") => rpc<KeyDirState>("mail.wkd.state", { page, q });
export const setPublish = (publish: boolean) => rpc<{ ok: boolean }>("mail.wkd.publish", { publish });
export const setHidden = (address_id: string, hidden: boolean) => rpc<{ ok: boolean }>("mail.wkd.hide", { address_id, hidden });
export const checkAddress = (address: string) => rpc<{ ok: boolean; found: boolean }>("mail.wkd.check", { address });

/** The state words of one mailbox row (pure, tested). */
export function rowState(r: KeyDirRow, publish: boolean): { label: string; tone: "ok" | "warn" | "plain" } {
  if (!r.key) return { label: "No key yet", tone: "plain" };
  if (!publish) return { label: "Directory off", tone: "warn" };
  return r.hidden ? { label: "Hidden", tone: "warn" } : { label: "Listed", tone: "ok" };
}

/** The line under the company switch (pure, tested). */
export function publishWords(publish: boolean): string {
  return publish
    ? "On. Mailboxes with a key are listed, except the ones you hide below."
    : "Off. No mailbox of your company is listed. Mail that is already locked still opens.";
}

export const OFF_CONFIRM =
  "Other mail systems will stop finding your keys within a minute. Mail that is already locked still opens. You can turn it on again at any time.";
export const NOT_FOUND_WORDS =
  "Other mail systems get the same answer for a hidden mailbox, a mailbox without a key and an address that does not exist, so nobody can tell them apart.";

/** The words of a company domain's own key address (pure, tested). */
export function domainWords(d: KeyDirDomain): { label: string; tone: "ok" | "warn" | "plain"; help: string } {
  const host = `openpgpkey.${d.domain}`;
  switch (d.state) {
    case "ready":
      return { label: "Ready", tone: "ok", help: `Other mail systems find your keys at ${host}.` };
    case "waiting":
      return { label: "Setting up", tone: "warn", help: `${host} points to us. The secure certificate is being prepared; this takes a few minutes.` };
    case "no_dns":
      return { label: "Add one DNS record", tone: "warn", help: `At your domain provider, add a CNAME record for ${host} pointing to anexomail.com. Until then your keys are found at your own domain.` };
    default:
      return { label: "Checking", tone: "plain", help: `We check ${host} every 10 minutes.` };
  }
}

/** "1–100 of 2,340" (pure, tested). */
export function pageWords(page: number, size: number, shown: number, total: number): string {
  if (total <= 0 || shown <= 0) return "No mailboxes";
  const from = page * size + 1;
  return `${from.toLocaleString("en-GB")}–${(from + shown - 1).toLocaleString("en-GB")} of ${total.toLocaleString("en-GB")}`;
}

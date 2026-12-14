/** Workspace identity domain — locked. User never types this. */
export const ANEXOMAIL_DOMAIN = "anexomail.com";

/** Keep only the mailbox name. Full paste `name@anything` becomes `name`. */
export function anexomailLocalPart(raw: string): string {
  const trimmed = raw.trim().toLowerCase();
  const before = trimmed.includes("@") ? trimmed.slice(0, trimmed.indexOf("@")) : trimmed;
  return before.replace(/[^a-z0-9._-]/g, "");
}

/** Always `local@anexomail.com`. Empty local → empty string. */
export function anexomailAddress(raw: string): string {
  const local = anexomailLocalPart(raw);
  return local ? `${local}@${ANEXOMAIL_DOMAIN}` : "";
}

// ---- S5 TWO-ID (15 Dec 2026, SQL E242): one account, two sign-in names. The sign-in box keeps @anexomail.com printed by default; a person of a
// Business package may type a whole company address instead (the server decides: only a living company sign-in name opens the account). ----------

const LOCAL_RE = /^[a-z0-9]([a-z0-9._-]{0,62}[a-z0-9])?$/;
const LABEL_RE = /^[a-z0-9]([a-z0-9-]{0,61}[a-z0-9])?$/;

/** A whole company address (never @anexomail.com), in the same shape the server accepts (Rust company_address, SQL sign_in_name_shape242). Else null. */
export function companyAddress(raw: string): string | null {
  const t = raw.trim().toLowerCase();
  if (t.length > 254 || t.split("@").length !== 2) return null;
  const [local, domain] = t.split("@");
  if (!LOCAL_RE.test(local)) return null;
  const labels = domain.split(".");
  if (labels.length < 2 || !labels.every((l) => LABEL_RE.test(l))) return null;
  if (domain === ANEXOMAIL_DOMAIN || domain.endsWith(`.${ANEXOMAIL_DOMAIN}`)) return null;
  return t;
}

/** What the sign-in box keeps while a person types: a bare name stays a name; with an @ the whole text is kept (lower case, no spaces);
 *  a complete @anexomail.com address folds back to the name, so the printed suffix returns. */
export function signInBoxText(raw: string): string {
  const t = raw.toLowerCase().replace(/\s+/g, "");
  const at = t.indexOf("@");
  if (at < 0) return t.replace(/[^a-z0-9._-]/g, "");
  const local = t.slice(0, at).replace(/[^a-z0-9._-]/g, "");
  const domain = t.slice(at + 1).replace(/@/g, "").replace(/[^a-z0-9.-]/g, "");
  if (domain === ANEXOMAIL_DOMAIN) return local;
  return `${local}@${domain}`.slice(0, 254);
}

/** True while the box shows a company address being typed (the printed @anexomail.com suffix is hidden then). */
export function signInBoxIsCompany(value: string): boolean {
  return value.includes("@");
}

export type SignInName =
  | { kind: "anexomail"; address: string }
  | { kind: "company"; address: string }
  | { kind: "unfinished" }
  | { kind: "empty" };

/** The name the sign-in doors are asked with: the company address when a whole one was typed, else name@anexomail.com. */
export function signInName(raw: string): SignInName {
  const t = raw.trim().toLowerCase();
  if (!t) return { kind: "empty" };
  if (t.includes("@")) {
    const c = companyAddress(t);
    if (c) return { kind: "company", address: c };
    if (t.endsWith(`@${ANEXOMAIL_DOMAIN}`)) {
      const a = anexomailAddress(t);
      return a ? { kind: "anexomail", address: a } : { kind: "empty" };
    }
    return { kind: "unfinished" };
  }
  const a = anexomailAddress(t);
  return a ? { kind: "anexomail", address: a } : { kind: "empty" };
}

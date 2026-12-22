// Business Max reader: S/MIME and OpenPGP badges (his 23 Dec 2026 02:18 list, "S/MIME / PGP interop cues"; 02:5x word: write it).
// Pure: reads only what the message itself carries (the text part and the attachment types) and names it in plain words.
// It never says "verified": checking a foreign S/MIME or PGP signature needs the sender's certificate, which this badge
// does not claim. A mail locked with the person's own Anexomail key (RFC 9980) keeps its own screen (LockedMailBody).

export type SecurityBadge = { kind: "pgp-locked" | "pgp-signed" | "smime-signed" | "smime-locked" | "pgp-key"; label: string; detail: string };

type Att = { filename?: string | null; mime_type?: string | null };

const has = (atts: Att[], test: (mime: string, name: string) => boolean) =>
  atts.some((a) => test((a.mime_type ?? "").toLowerCase().split(";")[0].trim(), (a.filename ?? "").toLowerCase()));

export function mailSecurityBadges(msg: { body_text?: string | null; attachments?: Att[] | null }): SecurityBadge[] {
  const body = (msg.body_text ?? "").trimStart();
  const atts = msg.attachments ?? [];
  const out: SecurityBadge[] = [];
  if (body.startsWith("-----BEGIN PGP MESSAGE-----") || has(atts, (m, n) => m === "application/pgp-encrypted" || n.endsWith(".pgp") || n === "encrypted.asc")) {
    out.push({ kind: "pgp-locked", label: "PGP locked", detail: "The sender locked this mail with OpenPGP." });
  }
  if (body.startsWith("-----BEGIN PGP SIGNED MESSAGE-----") || has(atts, (m, n) => m === "application/pgp-signature" || n === "signature.asc")) {
    out.push({ kind: "pgp-signed", label: "PGP signed", detail: "The sender added an OpenPGP signature. Anexomail shows it, it does not check it." });
  }
  if (has(atts, (m, n) => m === "application/pkcs7-signature" || m === "application/x-pkcs7-signature" || n === "smime.p7s" || n.endsWith(".p7s"))) {
    out.push({ kind: "smime-signed", label: "S/MIME signed", detail: "The sender added an S/MIME signature. Anexomail shows it, it does not check it." });
  }
  if (has(atts, (m, n) => m === "application/pkcs7-mime" || m === "application/x-pkcs7-mime" || n === "smime.p7m" || n.endsWith(".p7m"))) {
    out.push({ kind: "smime-locked", label: "S/MIME locked", detail: "The sender locked this mail with S/MIME." });
  }
  if (has(atts, (m) => m === "application/pgp-keys") || /-----BEGIN PGP PUBLIC KEY BLOCK-----/.test(body)) {
    out.push({ kind: "pgp-key", label: "Public key attached", detail: "The sender attached an OpenPGP public key." });
  }
  return out;
}

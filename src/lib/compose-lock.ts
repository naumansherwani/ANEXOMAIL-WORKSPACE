/**
 * AWAM AW-PQC N4 on the screen: the ONE lock switch in New email (approved demo v3: "Lock when possible", "Always lock", "Lock off").
 * Business Premium and Business Max only; every other package sends exactly as before (the switch is not drawn, nothing is asked).
 * The words, the subject and every file are locked TOGETHER inside the mail by the engine (mail.pqc.lock, RFC 9980 + RFC 9788 protected entity); the
 * mail then leaves with the outer subject "[...]" and NO separate file, through the same send and 30 second hold as always. No technology word on screen.
 */
import { ApiError } from "@/lib/api";
import { rpc } from "@/lib/rpc";

export type LockChoice = "when_possible" | "always" | "off";
export type CompanyMode = "off" | "when_every_key" | "always";

/** Who sees the switch (pure). */
export function lockSwitchShown(billed: string | null | undefined): boolean {
  return billed === "business_premium" || billed === "business_max";
}

/** The switch the person starts with (pure): the company setting decides; "always" can not be turned off by a person. */
export function startChoice(mode: CompanyMode | null): LockChoice {
  if (mode === "always") return "always";
  if (mode === "off") return "off";
  return "when_possible";
}
export function choiceLocked(mode: CompanyMode | null): boolean {
  return mode === "always";
}

export const LOCK_CHOICES: { id: LockChoice; label: string; hint: string }[] = [
  { id: "when_possible", label: "Lock when possible", hint: "Locked when every person has a mail key. Otherwise it is sent as usual." },
  { id: "always", label: "Always lock", hint: "Sent only when it can be locked for every person." },
  { id: "off", label: "Lock off", hint: "Sent as usual." },
];

export type LockFileIn = { name: string; type: string; data_b64: string };
export type LockAnswer = { ok: boolean; armored: string; outer_subject: string | null; protected: boolean; locked_for?: number };

/** What happens after the lock door answered (pure, tested). */
export type LockStep =
  | { kind: "send_locked"; body: string; subject: string; dropFiles: boolean }
  | { kind: "send_plain"; note: string | null }
  | { kind: "stop"; words: string };

export function afterLock(choice: LockChoice, answer: LockAnswer | null, error: { code?: string; message?: string } | null, subject: string): LockStep {
  if (choice === "off") return { kind: "send_plain", note: null };
  if (answer?.ok && answer.armored) {
    return { kind: "send_locked", body: answer.armored, subject: answer.protected ? (answer.outer_subject ?? "[...]") : subject, dropFiles: answer.protected };
  }
  const code = error?.code ?? "";
  if (code === "key_missing" && choice === "when_possible") return { kind: "send_plain", note: "Sent without the lock: some people have no mail key yet." };
  if (choice === "when_possible" && (code === "off" || code === "not_allowed")) return { kind: "send_plain", note: null };
  // Found live 23 Dec 2026 06:1x PKT: a mail with an empty message and no file has nothing to lock; "Lock when possible" then sends it as
  // usual (it was stopped with "could not be recorded"), and "Always lock" asks for a message in plain words.
  if (code === "bad_lock" && choice === "when_possible") return { kind: "send_plain", note: null };
  if (code === "bad_lock") return { kind: "stop", words: "Write a message or attach a file first. An empty mail cannot be locked." };
  return { kind: "stop", words: error?.message || "The mail could not be locked. Nothing was sent." };
}

export async function fileToB64(f: Blob): Promise<string> {
  const b = new Uint8Array(await f.arrayBuffer());
  let s = "";
  for (let i = 0; i < b.length; i += 0x8000) s += String.fromCharCode(...b.subarray(i, i + 0x8000));
  return btoa(s);
}

export const fetchLockMode = () => rpc<{ ok: boolean; mode: CompanyMode }>("mail.pqc.lock.mode", {});

/** Asks the engine to lock; never throws: the answer or the refusal comes back for afterLock. */
export async function askLock(input: { to: string[]; from: string | null; subject: string; text: string; files: LockFileIn[] }): Promise<{ answer: LockAnswer | null; error: { code?: string; message?: string } | null }> {
  try {
    const answer = await rpc<LockAnswer>("mail.pqc.lock", {
      to: input.to,
      ...(input.from ? { from: input.from } : {}),
      subject: input.subject,
      text: input.text,
      files: input.files,
    });
    return { answer, error: null };
  } catch (e) {
    const err = e as ApiError & { code?: string };
    return { answer: null, error: { code: err.code, message: err.message } };
  }
}

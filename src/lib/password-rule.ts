/** His 1 Jan 2027 05:23 word: a new password carries letters, numbers and a special character; 6 to 15 characters. The engine holds the same rule (acctx_core::new_password_ok). */
export const PASSWORD_RULE = "Use 6 to 15 characters with letters, numbers and a special character like ! or $.";
export const PASSWORD_PARTS: readonly { name: string; ok: (p: string) => boolean }[] = [
  { name: "6 to 15 characters", ok: (p) => [...p].length >= 6 && [...p].length <= 15 },
  { name: "a letter", ok: (p) => /\p{L}/u.test(p) },
  { name: "a number", ok: (p) => /[0-9]/.test(p) },
  { name: "a special character", ok: (p) => /[^\p{L}\p{N}\s\p{Cc}]/u.test(p) },
];
export const newPasswordOk = (p: string): boolean => PASSWORD_PARTS.every((x) => x.ok(p));

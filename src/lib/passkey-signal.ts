// S5 TWO-ID (15 Dec 2026): the WebAuthn Signal API. The site tells the browser's passkey manager three true things, so the passkey list a person
// sees never goes stale (Chrome 132+, Edge 132+, Safari 26+; Firefox has no Signal API yet and simply keeps the old label, which harms nothing):
//
//   1. signalCurrentUserDetails    the name shown on the account's passkeys (the company address once one is a sign-in name, else name@anexomail.com);
//   2. signalAllAcceptedCredentials the passkeys the account still accepts, so a passkey removed on the Account page vanishes from the manager;
//   3. signalUnknownCredential     a passkey the server no longer knows (offered at sign-in), so the manager stops offering it.
//
// A passkey belongs to the ACCOUNT (user.id = the account id, server/rust/passkey_glue.rs), never to a sign-in name, so none of this changes who can sign in:
// it only keeps the labels right. Every call is feature-detected, never throws, and sends nothing to any server.

type SignalApi = {
  signalCurrentUserDetails?: (o: { rpId: string; userId: string; name: string; displayName: string }) => Promise<void>;
  signalAllAcceptedCredentials?: (o: { rpId: string; userId: string; allAcceptedCredentialIds: string[] }) => Promise<void>;
  signalUnknownCredential?: (o: { rpId: string; credentialId: string }) => Promise<void>;
};

/** base64url (no padding) of the UTF-8 bytes of a text: the same form the server gives user.id at registration (b64url of the account id text). */
export function b64urlOfText(text: string): string {
  const bytes = new TextEncoder().encode(text);
  let bin = "";
  for (const b of bytes) bin += String.fromCharCode(b);
  return btoa(bin).replace(/\+/g, "-").replace(/\//g, "_").replace(/=+$/, "");
}

const UUID_RE = /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i;
const B64URL_RE = /^[A-Za-z0-9_-]{16,1400}$/;

function api(scope?: unknown): SignalApi | null {
  const pk = (scope ?? (typeof window !== "undefined" ? (window as unknown as { PublicKeyCredential?: unknown }).PublicKeyCredential : undefined)) as SignalApi | undefined;
  return pk ? pk : null;
}

function rp(): string {
  return typeof window !== "undefined" ? window.location.hostname : "";
}

/** Which of the three signals this browser has (for the Account page and for tests). */
export function passkeySignalSupport(scope?: unknown): { name: boolean; accepted: boolean; unknown: boolean } {
  const a = api(scope);
  return {
    name: typeof a?.signalCurrentUserDetails === "function",
    accepted: typeof a?.signalAllAcceptedCredentials === "function",
    unknown: typeof a?.signalUnknownCredential === "function",
  };
}

/** 1. The name shown on this account's passkeys. Returns true when the browser was told. */
export async function signalPasskeyName(accountId: string, name: string, scope?: unknown, rpId: string = rp()): Promise<boolean> {
  const a = api(scope);
  const shown = name.trim().toLowerCase();
  if (!a?.signalCurrentUserDetails || !UUID_RE.test(accountId) || !shown || shown.length > 254 || !rpId) return false;
  try {
    await a.signalCurrentUserDetails({ rpId, userId: b64urlOfText(accountId.toLowerCase()), name: shown, displayName: shown });
    return true;
  } catch {
    return false;
  }
}

/** 2. The passkeys the account still accepts. An EMPTY list is never sent (it would hide every passkey of the account in the manager);
 *  the list is sent only when the server gave the credential ids of ALL rows. */
export async function signalAcceptedPasskeys(accountId: string, credentialIds: Array<string | null | undefined>, scope?: unknown, rpId: string = rp()): Promise<boolean> {
  const a = api(scope);
  if (!a?.signalAllAcceptedCredentials || !UUID_RE.test(accountId) || !rpId) return false;
  if (credentialIds.length === 0 || !credentialIds.every((c) => typeof c === "string" && B64URL_RE.test(c))) return false;
  try {
    await a.signalAllAcceptedCredentials({ rpId, userId: b64urlOfText(accountId.toLowerCase()), allAcceptedCredentialIds: credentialIds as string[] });
    return true;
  } catch {
    return false;
  }
}

/** 3. A passkey the server does not know any more (its answer was passkey_unknown): the manager may stop offering it. */
export async function signalUnknownPasskey(credentialId: string, scope?: unknown, rpId: string = rp()): Promise<boolean> {
  const a = api(scope);
  if (!a?.signalUnknownCredential || !B64URL_RE.test(credentialId) || !rpId) return false;
  try {
    await a.signalUnknownCredential({ rpId, credentialId });
    return true;
  } catch {
    return false;
  }
}

/** A key made on Create your workspace that is a dummy now: the device stops offering it. */
export const signalPasskeyGone = (credentialId: string): Promise<boolean> => signalUnknownPasskey(credentialId);
/** A key made before the account carries the number of the visit as its user id (already base64url, as the server gave it); the address becomes its name. */
export async function signalPasskeyNamed(handle: string, name: string, scope?: unknown, rpId: string = rp()): Promise<boolean> {
  const a = api(scope);
  if (!a?.signalCurrentUserDetails || !B64URL_RE.test(handle) || !name || name.length > 254 || !rpId) return false;
  try {
    await a.signalCurrentUserDetails({ rpId, userId: handle, name, displayName: name });
    return true;
  } catch {
    return false;
  }
}

/** True when a failed passkey sign-in means "the server does not know this passkey" (the only case signal 3 is for). */
export function isUnknownPasskeyError(e: unknown): boolean {
  const code = (e as { code?: string } | null)?.code;
  const msg = e instanceof Error ? e.message : "";
  return code === "passkey_unknown" || msg === "passkey_unknown";
}

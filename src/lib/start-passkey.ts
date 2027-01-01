/**
 * AW-PASSKEY-FIRST (his 1 Jan 2027 05:23 word): the passkey is made on Create your workspace, before the payment. The public half waits in the vault
 * (SQL E298); the finger, the face and the private half never leave the device. Who does not pay leaves a dummy, here and on his device.
 */
import { signalPasskeyGone, signalPasskeyNamed } from "@/lib/passkey-signal";
import { deviceLabel, passkeySupported } from "@/lib/passkey";
import { rpc } from "@/lib/rpc";

const KEPT = "anexo.start.passkey"; // the number of the key and of the visit, both public; only to keep the list of his device right
type Kept = { id: string; handle: string };
function kept(): Kept | null {
  try {
    const k = JSON.parse(window.localStorage.getItem(KEPT) ?? "null") as Partial<Kept> | null;
    return k && typeof k.id === "string" && typeof k.handle === "string" ? { id: k.id, handle: k.handle } : null;
  } catch {
    return null;
  }
}
function keep(k: Kept | null): void {
  try {
    if (k) window.localStorage.setItem(KEPT, JSON.stringify(k));
    else window.localStorage.removeItem(KEPT);
  } catch {
    /* a private window: the list of the device is not corrected, nothing else changes */
  }
}

export type KeyReader = "this_device" | "phone" | "machine";
export const READER_WORDS: Record<KeyReader, string> = {
  this_device: "Saved on this device",
  phone: "Saved on your phone",
  machine: "Saved on your fingerprint key",
};
export const NO_PASSKEY_HERE = "This browser can't make passkeys. Go on to the payment and make it afterwards, or open this page in an up-to-date Chrome, Edge, Safari or Firefox.";

/** One press: his device asks for the finger, the face or the PIN, and the public half goes to the vault. */
export async function makeStartPasskey(key: string): Promise<KeyReader> {
  if (!passkeySupported()) throw new Error(NO_PASSKEY_HERE);
  const q = await rpc<{ publicKey: PublicKeyCredentialCreationOptionsJSON }>("signup.passkey.options", { key });
  let made: Credential | null;
  try {
    made = await navigator.credentials.create({ publicKey: PublicKeyCredential.parseCreationOptionsFromJSON(q.publicKey) });
  } catch (e) {
    throw new Error((e as { name?: string }).name === "NotAllowedError" ? "No passkey was made. Press the button once more when you are ready." : "Your device could not make the passkey. Try again, or choose your phone.");
  }
  if (!made) throw new Error("No passkey was made.");
  const answer = (made as PublicKeyCredential).toJSON() as Record<string, unknown>;
  const mine: Kept = { id: made.id, handle: q.publicKey.user.id };
  try {
    const r = await rpc<{ reader: KeyReader }>("signup.passkey.verify", { ...answer, key, label: deviceLabel() });
    const before = kept();
    if (before && before.id !== mine.id) void signalPasskeyGone(before.id); // made again: the first one is a dummy now
    keep(mine);
    return r.reader in READER_WORDS ? r.reader : "this_device";
  } catch (e) {
    void signalPasskeyGone(mine.id); // we do not know this key, so his device should not offer it
    throw e;
  }
}

/** He changed his mind before he paid: the vault keeps a dummy, and the key leaves the list of his device. */
export async function forgetStart(key: string): Promise<void> {
  await rpc("signup.forget", { key });
  const k = kept();
  if (k) void signalPasskeyGone(k.id);
  keep(null);
}

/** His account has an address now: the passkey on his device carries it as its name. */
export async function nameStartPasskey(address: string): Promise<void> {
  const k = kept();
  if (k && address) await signalPasskeyNamed(k.handle, address);
  keep(null);
}

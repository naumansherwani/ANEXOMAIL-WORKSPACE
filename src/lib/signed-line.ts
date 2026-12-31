/**
 * The signed line on the landing page (LD5-7): a REAL answer of the engine, never a signature made in the page.
 * One public door (status.public, signed Ed25519 AND ML-DSA-65) is asked over the same verified road the site uses. The bytes and the check itself are kept,
 * so the visitor can change one letter and see his own browser refuse the changed answer with the same rule.
 */
import { newNonce, rpcPublicVerifiedWith, type PublicDeps } from "./answer-verify";
import { getKernel } from "./kernel/boot";
import type { Kernel } from "./kernel/kernel";

type Check = Parameters<Kernel["answerVerify"]>[0];

export type SignedLine = {
  /** the part of the answer that is shown and may be changed */
  text: string;
  /** the whole answer as it was signed */
  body: string;
  /** 0 = both signatures are right for these exact bytes */
  check(text: string): boolean;
};

/** The piece of the answer a person can read: the time of the record, else the first letters of the answer. */
export function readablePart(body: string): [start: number, end: number] {
  const m = /"updated_at":"([^"]+)"/.exec(body);
  if (m) return [m.index, m.index + m[0].length];
  return [0, Math.min(60, body.length)];
}

export async function askSignedLine(deps?: PublicDeps): Promise<SignedLine> {
  let kept: Check | null = null;
  let kernel: Pick<Kernel, "answerVerify"> | null = null;
  const base: PublicDeps = deps ?? {
    fetchFn: (u, i) => fetch(u, i),
    kernel: () => getKernel(),
    nonce: newNonce,
    nowS: () => Math.floor(Date.now() / 1000),
    steadyMs: () => performance.now(),
    base: (import.meta.env["VITE_API_URL"] as string | undefined)?.replace(/\/$/, "") ?? "",
  };
  await rpcPublicVerifiedWith(
    {
      ...base,
      kernel: async () => {
        kernel = await base.kernel();
        const k = kernel;
        return k && { answerVerify: (a: Check) => ((kept = a), k.answerVerify(a)) };
      },
    },
    "status.public",
    {},
  );
  const seen = kept as Check | null;
  const k = kernel as Pick<Kernel, "answerVerify"> | null;
  if (!seen || !k) throw new Error("no_signed_answer");
  const body = new TextDecoder().decode(seen.body);
  const [a, b] = readablePart(body);
  return {
    text: body.slice(a, b),
    body,
    check: (text) => k.answerVerify({ ...seen, body: new TextEncoder().encode(body.slice(0, a) + text + body.slice(b)) }) === 0,
  };
}

/** Change one letter or digit, always to a different one. */
export function changeOne(text: string): string {
  const i = text.search(/\d(?=[^\d]*$)/);
  const at = i >= 0 ? i : Math.max(0, text.length - 1);
  const c = text[at] ?? "";
  return text.slice(0, at) + (c === "7" ? "3" : "7") + text.slice(at + 1);
}

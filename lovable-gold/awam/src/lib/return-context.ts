
// F3 "Return to exact context" (his 17 Dec 2026 00:38 PKT word, F series of strict tier isolation):
// after an upgrade or a package change the person lands back on the working page he came from, not on
// a generic dashboard. Only an internal path of this site under /app is kept (safeReturn: never "//",
// a scheme, a backslash or ".."), so the return can never send a person to another website.
// Browser storage is a convenience only: if it is blocked the person lands on the fallback.
import { safeReturn } from "./policy-return";

export const WORK_RETURN_KEY = "anexo.work.return";
const NOT_A_WORK_PAGE = ["/app/billing", "/app/billing/"];

export function workPathOk(path: unknown): path is string {
  const p = safeReturn(path);
  if (!p) return false;
  if (!(p === "/app" || p.startsWith("/app/"))) return false;
  return !NOT_A_WORK_PAGE.some((x) => p === x || p.startsWith(`${x}/`));
}

type Store = Pick<Storage, "getItem" | "setItem">;

function store(): Store | null {
  try {
    return typeof window !== "undefined" ? window.sessionStorage : null;
  } catch {
    return null;
  }
}

export function rememberWorkPage(path: unknown, s: Store | null = store()): void {
  if (!s || !workPathOk(path)) return;
  try {
    s.setItem(WORK_RETURN_KEY, path);
  } catch {
    /* storage blocked: the fallback is used */
  }
}

export function workReturnTarget(fallback: string, s: Store | null = store()): string {
  try {
    const v = s?.getItem(WORK_RETURN_KEY);
    return workPathOk(v) ? v : fallback;
  } catch {
    return fallback;
  }
}

/** The /checkout/done page follows a return address only when it is an internal path of this site. */
export function checkoutReturnOk(v: unknown): string | null {
  return safeReturn(v) ?? null;
}

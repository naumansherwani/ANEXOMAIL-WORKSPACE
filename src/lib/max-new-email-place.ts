// His 23 Dec 2026 08:04 word: "OPTION B CHOOSE KIYA HAI PERFECT HAI APPROVED HAI CODE LIKHO".
// Business Max only: the New email button leaves the folder list and sits in the top bar,
// left of the one search (approved demo AWAM-MAX-NEW-EMAIL-PLACE-DEMO-23DEC.html, option B).
// Phone keeps the round button. One event opens compose from anywhere in the workspace.

export const MAX_COMPOSE_EVENT = "ax:max-compose";
export const MAX_COMPOSE_PENDING_KEY = "ax.max.compose.pending";

/** True when the person is already inside the mailbox, so the event alone opens compose. */
export function isMailPath(pathname: string): boolean {
  return /^\/app\/mail(\/|$)/.test(pathname || "");
}

/** Ask for compose: inside the mailbox fire the event, elsewhere leave a one-time mark and go to the Inbox. */
export function requestMaxCompose(pathname: string, go: () => void): void {
  if (isMailPath(pathname)) {
    window.dispatchEvent(new CustomEvent(MAX_COMPOSE_EVENT));
    return;
  }
  try {
    sessionStorage.setItem(MAX_COMPOSE_PENDING_KEY, "1");
  } catch {
    /* storage may be blocked; the person lands in the Inbox and presses again */
  }
  go();
}

/** Read and clear the one-time mark left by requestMaxCompose. */
export function takeMaxComposePending(): boolean {
  try {
    const v = sessionStorage.getItem(MAX_COMPOSE_PENDING_KEY);
    if (v) sessionStorage.removeItem(MAX_COMPOSE_PENDING_KEY);
    return v === "1";
  } catch {
    return false;
  }
}

// His 23 Dec 2026 09:35 word with a photo of the founder mailbox: inside the mailbox New email is the big
// button at the top of the folder column, above FOLDERS (the founder pattern); the mailbox marks the body
// and the top bar copy steps aside there. On every other page the top bar button stays beside the search.
export const MAX_OVER_RAIL_ATTR = "data-ax-new-over-rail";

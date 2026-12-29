import { useEffect, useState } from "react";

/** When these numbers were read, and a button that reads them again. Nothing here moves by itself (his 29 Dec 2026 13:39 word: only Today is live). */
export function sinceWords(at: number, now: number) {
  const m = Math.max(0, Math.floor((now - at) / 60_000));
  return m < 1 ? "Updated just now" : m < 60 ? `Updated ${m} min ago` : `Updated ${Math.floor(m / 60)} h ago`;
}
export function Fresh({ at, busy, refresh }: { at: number; busy: boolean; refresh: () => void }) {
  const [now, setNow] = useState(() => Date.now());
  useEffect(() => { const t = setInterval(() => setNow(Date.now()), 30_000); return () => clearInterval(t); }, []);
  if (!at) return null;
  return (
    <p className="ax-caption flex flex-wrap items-center gap-2 text-muted-foreground" data-fresh>
      <span>{sinceWords(at, Math.max(now, at))}</span>
      <button type="button" disabled={busy} onClick={refresh} className="ax-tap ax-press inline-flex min-h-9 items-center rounded-full border border-border px-3 font-semibold text-foreground disabled:opacity-60">Refresh</button>
    </p>
  );
}

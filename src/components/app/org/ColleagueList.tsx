/**
 * Colleague list (his 24 Dec 2026 07:39 word: the LAST task of that list). Every active colleague of the company with the photo and the designation under it.
 * Door: me.photo.team (signed me. area, checked by the Rust WASM kernel). Each photo is loaded through loadPicture(), which shows a picture ONLY after the
 * kernel recomputed its SHA-256 AND SHA-512 (SQL E272). A photo that is not proven shows the initials instead. Every package.
 */
import { useQuery } from "@tanstack/react-query";
import { useEffect, useState } from "react";

import { SectionTitle } from "@/components/app/org/OrgBits";
import { countLine, filterColleagues, initialsOf, readColleagues, type Colleague } from "@/lib/colleague-list-pure";
import { loadPicture } from "@/lib/photo-vault";
import { rpc } from "@/lib/rpc";

function Face({ c }: { c: Colleague }) {
  const [url, setUrl] = useState<string | null>(null);
  useEffect(() => {
    if (!c.photo) return;
    let gone = false;
    let made: string | null = null;
    void loadPicture("small", c.user_id).then((p) => {
      made = p.url;
      if (!gone) setUrl(p.url);
      else if (p.url) URL.revokeObjectURL(p.url);
    });
    return () => {
      gone = true;
      if (made) URL.revokeObjectURL(made);
    };
  }, [c.user_id, c.version, c.photo]);
  return url ? (
    <img src={url} alt="" className="size-16 shrink-0 rounded-full object-cover ring-1 ring-border" />
  ) : (
    <span aria-hidden="true" className="grid size-16 shrink-0 place-items-center rounded-full bg-secondary text-lg font-semibold text-foreground ring-1 ring-border">
      {initialsOf(c.name)}
    </span>
  );
}

export function ColleagueListSection() {
  const [q, setQ] = useState("");
  const team = useQuery({ queryKey: ["me.photo.team"], queryFn: async () => readColleagues(await rpc("me.photo.team", {})), staleTime: 60_000 });
  const all = team.data ?? [];
  const shown = filterColleagues(all, q);
  return (
    <section className="mt-10" data-testid="colleague-list">
      <SectionTitle title="Your colleagues" hint="Everyone active in your company, with the photo and the role they chose." />
      <div className="ax-plane rounded-2xl p-ax-5">
        <div className="flex flex-wrap items-center gap-3">
          <label htmlFor="colleague-q" className="sr-only">
            Find a colleague
          </label>
          <input
            id="colleague-q"
            type="search"
            value={q}
            onChange={(e) => setQ(e.target.value)}
            placeholder="Find by name or role"
            className="min-h-11 w-full max-w-sm rounded-xl border border-border bg-background px-3 text-[14px] text-foreground"
          />
          <span className="ax-caption text-muted-foreground">{team.isSuccess ? countLine(shown.length, all.length) : ""}</span>
        </div>
        {team.isError ? (
          <p className="ax-caption mt-4 text-muted-foreground">Data unavailable. Please try again in a moment.</p>
        ) : team.isLoading ? (
          <p className="ax-caption mt-4 text-muted-foreground">Loading your colleagues…</p>
        ) : (
          <ul className="mt-4 grid gap-3 sm:grid-cols-2 lg:grid-cols-3">
            {shown.map((c) => (
              <li key={c.user_id} className="flex min-w-0 items-center gap-3 rounded-xl border border-border p-3">
                <Face c={c} />
                <div className="min-w-0">
                  <p className="truncate text-[15px] font-semibold text-foreground">{c.name ?? "Member"}</p>
                  {c.designation && <p className="truncate text-[13px] text-muted-foreground">{c.designation}</p>}
                </div>
              </li>
            ))}
          </ul>
        )}
      </div>
    </section>
  );
}

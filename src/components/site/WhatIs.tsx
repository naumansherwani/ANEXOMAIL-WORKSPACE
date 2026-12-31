import { useState, type ReactNode } from "react";
import { Link } from "@tanstack/react-router";
import { ArrowRight } from "lucide-react";

import { Dialog, DialogContent, DialogDescription, DialogTitle } from "@/components/ui/dialog";
import { PAGE_ANSWERS, WHAT_IS, type WhatKey } from "@/lib/what-is";

/** A badge or card that explains itself: press it and it says what it is, what it does for you, and how you check it (his 31 Dec 2026 21:39 word). */
export function WhatIs({ k, className, children, more }: { k: WhatKey; className?: string; children: ReactNode; more?: boolean }) {
  const [open, setOpen] = useState(false);
  const w = WHAT_IS[k];
  return (
    <>
      <button type="button" data-what={k} aria-haspopup="dialog" onClick={() => setOpen(true)} className={`ax-what ${className ?? ""}`}>
        {children}
        {more && (
          <span className="ax-what-more">
            What this does for you <ArrowRight aria-hidden="true" />
          </span>
        )}
      </button>
      <Dialog open={open} onOpenChange={setOpen}>
        <DialogContent className="max-h-[calc(100dvh-32px)] w-[calc(100vw-32px)] overflow-y-auto rounded-2xl border-border bg-card p-6 text-left sm:p-8">
          <DialogTitle className="pr-10 text-xl leading-tight text-foreground">{w.title}</DialogTitle>
          <DialogDescription className="text-[15px] leading-relaxed text-muted-foreground">{w.what}</DialogDescription>
          <div>
            <p className="text-[13px] font-semibold text-foreground">What it does for you</p>
            <p className="mt-1 text-[15px] leading-relaxed text-muted-foreground">{w.you}</p>
          </div>
          <div>
            <p className="text-[13px] font-semibold text-foreground">Check it yourself</p>
            <p className="mt-1 text-[15px] leading-relaxed text-muted-foreground">{w.check}</p>
          </div>
          <Link
            to={w.go.to}
            {...(w.go.hash ? { hash: w.go.hash } : {})}
            onClick={() => setOpen(false)}
            className="mt-1 inline-flex min-h-11 items-center gap-2 justify-self-start rounded-lg border border-steel/40 px-5 text-sm font-semibold text-foreground transition-colors hover:border-steel"
          >
            {w.go.words} <ArrowRight className="size-4" aria-hidden="true" />
          </Link>
        </DialogContent>
      </Dialog>
    </>
  );
}

/** Under the heading of a page: the questions it answers, each one a way to its answer. */
export function PageAnswers({ page, center }: { page: keyof typeof PAGE_ANSWERS; center?: boolean }) {
  return (
    <nav aria-label="What this page answers" className={`mt-7 flex flex-wrap gap-2 ${center ? "justify-center" : ""}`}>
      {(PAGE_ANSWERS[page] ?? []).map((a) => {
        const c = "inline-flex min-h-11 items-center rounded-full border border-border bg-card/60 px-4 text-left text-[13px] font-semibold text-foreground transition-colors hover:border-steel/60";
        return a.to ? (
          <Link key={a.q} to={a.to} {...(a.hash ? { hash: a.hash } : {})} className={c}>
            {a.q}
          </Link>
        ) : (
          <a key={a.q} href={`#${a.hash}`} className={c}>
            {a.q}
          </a>
        );
      })}
    </nav>
  );
}

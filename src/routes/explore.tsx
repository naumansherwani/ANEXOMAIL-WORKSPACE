import { useEffect, useRef, useState } from "react";
import { createFileRoute, Link } from "@tanstack/react-router";
import { Briefcase, CalendarDays, Check, Inbox, ListChecks, ShieldCheck } from "lucide-react";

import { SiteFooter } from "@/components/site/SiteFooter";
import { SiteNav } from "@/components/site/SiteNav";
import { AlpineWorld } from "@/components/site/world/AlpineWorld";
import { addLine, firstBroken, meetingHours, STEPS, type Line, type StepKey } from "@/lib/explore-story";

export const Route = createFileRoute("/explore")({
  head: () => ({
    meta: [
      { title: "Explore the workspace: one mail, followed through your whole company" },
      { name: "description", content: "Take a mail, keep a promise, book an hour, move a deal and close a lost laptop. Five steps in the ANEXOMAIL workspace, without an account." },
      { property: "og:title", content: "Explore the ANEXOMAIL workspace" },
      { property: "og:description", content: "One mail, followed through your whole company, in five steps you do yourself." },
      { property: "og:type", content: "website" },
      { name: "twitter:card", content: "summary_large_image" },
    ],
  }),
  component: ExplorePage,
});

const ICON = { mail: Inbox, promise: ListChecks, meeting: CalendarDays, deal: Briefcase, safety: ShieldCheck } as const;

function Scene({ k, done, hours }: { k: StepKey; done: boolean; hours: { theirs: string; yours: string } | null }) {
  if (k === "mail")
    return (
      <div className="ex-card">
        <p className="ex-row">
          <b>Sara Haddad</b>
          <span>to sales@yourcompany.com</span>
        </p>
        <p className="ex-strong">Office supplies for 40 people</p>
        <p>Could you send us an offer? We decide next week.</p>
        <p className="ex-tag" data-on={done}>{done ? "Taken by you" : "Nobody has answered yet"}</p>
      </div>
    );
  if (k === "promise")
    return (
      <div className="ex-card">
        <p>
          Hello Sara, <mark data-on={done}>I will send you the offer on Monday.</mark> Thank you for asking us.
        </p>
        <p className="ex-tag" data-on={done}>{done ? "Task: send the offer. You, Monday" : "A promise was found in your answer"}</p>
      </div>
    );
  if (k === "meeting")
    return (
      <div className="ex-card ex-two">
        <p>
          <span>Sara, Dubai</span>
          <b>{hours?.theirs ?? "\u2013"}</b>
        </p>
        <p>
          <span>You</span>
          <b>{hours?.yours ?? "\u2013"}</b>
        </p>
        <p className="ex-tag" data-on={done}>{done ? "In both calendars" : "Free for both of you"}</p>
      </div>
    );
  if (k === "deal")
    return (
      <div className="ex-card ex-board" data-on={done}>
        {["Qualified", "Proposal"].map((s) => (
          <div key={s}>
            <span>{s}</span>
          </div>
        ))}
        <p>
          <b>Haddad Trading</b>
          <span>Offer due Monday</span>
        </p>
      </div>
    );
  return (
    <div className="ex-card">
      {[
        ["Your phone", "Active now"],
        ["Your office computer", "Active today"],
        ["Your laptop", done ? "Ended" : "Last seen at the airport"],
      ].map(([a, b], i) => (
        <p key={a} className="ex-row" data-end={i === 2 && done}>
          <b>{a}</b>
          <span>{b}</span>
        </p>
      ))}
    </div>
  );
}

function ExplorePage() {
  const [step, setStep] = useState(0);
  const [chain, setChain] = useState<Line[]>([]);
  const [changed, setChanged] = useState(false);
  const [broken, setBroken] = useState(-1);
  const [hours, setHours] = useState<{ theirs: string; yours: string } | null>(null);
  const busy = useRef(false);
  const next = useRef<HTMLButtonElement>(null);

  useEffect(() => setHours(meetingHours(new Date(), Intl.DateTimeFormat().resolvedOptions().timeZone)), []);

  const shown = changed ? chain.map((l, i) => (i === 1 ? { ...l, text: l.text.replace("Monday", "Friday") } : l)) : chain;
  useEffect(() => {
    let gone = false;
    void firstBroken(shown).then((n) => !gone && setBroken(n));
    return () => {
      gone = true;
    };
    // the record is checked again whenever a line comes or changes
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, [chain, changed]);

  const s = STEPS[step]!;
  const done = chain.length > step;
  const Icon = ICON[s.key];
  const act = async () => {
    if (done || busy.current) return;
    busy.current = true;
    setChain(await addLine(chain, s.line, new Date().toLocaleTimeString("en-GB")));
    busy.current = false;
    next.current?.focus({ preventScroll: true });
  };
  const all = chain.length === STEPS.length;

  return (
    <div className="aw min-h-screen bg-background">
      <AlpineWorld scene="explore" />
      <SiteNav />
      <main className="aw-pg">
        <section className="ax-container pt-20 pb-10 md:pt-24">
          <p className="ax-eyebrow">Explore the workspace</p>
          <h1 className="mt-4 text-4xl text-foreground md:text-5xl">One mail. Follow it through your whole company.</h1>
          <p className="mt-5 max-w-xl text-base leading-relaxed text-muted-foreground">
            Five steps, and you do each one yourself. No account, no form. Sara and her company are an example; the
            record beside each step is really worked out in your own browser.
          </p>
        </section>

        <section id="tour" className="ax-container scroll-mt-24 pb-20" aria-label="The tour">
          <ol className="ex-rooms">
            {STEPS.map((x, i) => {
              const I = ICON[x.key];
              return (
                <li key={x.key}>
                  <button type="button" aria-current={i === step ? "step" : undefined} data-done={chain.length > i} disabled={i > chain.length} onClick={() => setStep(i)}>
                    {chain.length > i ? <Check aria-hidden="true" /> : <I aria-hidden="true" />}
                    {x.room}
                  </button>
                </li>
              );
            })}
          </ol>

          <div className="ex-room" key={s.key}>
            <h2>
              <Icon aria-hidden="true" /> {s.title}
            </h2>
            <p>{s.words}</p>
            <Scene k={s.key} done={done} hours={hours} />
            <p role="status" className="ex-said">
              {done ? s.done : "\u00a0"}
            </p>
            <div className="ex-acts">
              {!done && (
                <button type="button" className="ex-go" onClick={() => void act()}>
                  {s.act}
                </button>
              )}
              {done && step < STEPS.length - 1 && (
                <button type="button" ref={next} className="ex-go" onClick={() => setStep(step + 1)}>
                  Next: {STEPS[step + 1]!.room}
                </button>
              )}
              {all && step === STEPS.length - 1 && (
                <a href="#record" className="ex-go">
                  See what was written down
                </a>
              )}
            </div>
          </div>

          <div id="record" className="ex-record scroll-mt-24">
            <h2>The record of what you did</h2>
            <p>Every line carries the fingerprint of the line before it. Change one word, and your browser finds the line.</p>
            {shown.length === 0 ? (
              <p className="ex-empty">Take the first step, and its line stands here.</p>
            ) : (
              <ol>
                {shown.map((l, i) => (
                  <li key={i} data-bad={broken >= 0 && i >= broken}>
                    <span>{l.at}</span>
                    <b>{l.text}</b>
                    <code>{l.hash.slice(0, 16)}</code>
                  </li>
                ))}
              </ol>
            )}
            {shown.length > 1 && (
              <div className="ex-acts">
                <button type="button" onClick={() => setChanged(!changed)}>
                  {changed ? "Put the word back" : "Change one word"}
                </button>
                <p role="status" data-bad={broken >= 0}>
                  {broken >= 0 ? `Line ${broken + 1} is not the line that was written.` : `${shown.length} lines checked. All as they were written.`}
                </p>
              </div>
            )}
          </div>
        </section>

        <section className="ax-container pb-28">
          <h2 className="text-3xl text-foreground md:text-4xl">Your company, in the same rooms.</h2>
          <p className="mt-4 max-w-xl text-base leading-relaxed text-muted-foreground">
            One price for the whole company. Pricing says which package opens which room.
          </p>
          <div className="mt-8 flex flex-wrap gap-4">
            <Link to="/plans" className="inline-flex min-h-12 items-center rounded-lg bg-primary px-7 text-sm font-semibold text-primary-foreground transition-opacity hover:opacity-90">
              Choose your package
            </Link>
            <Link to="/app" className="inline-flex min-h-12 items-center rounded-lg border border-steel/40 bg-background/60 px-7 text-sm font-semibold text-foreground transition-colors hover:border-steel">
              I have an account
            </Link>
          </div>
        </section>
      </main>
      <SiteFooter />
    </div>
  );
}

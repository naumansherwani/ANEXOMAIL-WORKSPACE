import { createFileRoute } from "@tanstack/react-router";
import { useEffect, useState } from "react";

import { Box, Btn, Grid, Line, Page, Read, Said, Text } from "@/components/app/tools/kit";
import { WEEK, WHO_SEES, changed, formOf, rateFrom, reasonKey, reasonsOf, type Form, type Reason } from "@/lib/crm-settings";
import { usePipelines } from "@/lib/crm-setup";
import { list, str, useAct, useDoor, type Row } from "@/lib/tool-doors";

export const Route = createFileRoute("/app/crm/settings")({ component: CrmSettings });

const TICK = "ax-tap flex min-h-11 cursor-pointer items-center gap-3 rounded-[10px] border border-border px-3 text-[14px] text-foreground has-[:checked]:border-primary has-[:disabled]:cursor-default has-[:disabled]:opacity-70";

/** Who sees amounts, the currency and its rates, why deals are lost, the work week. Everybody may read; the engine decides who may change what. */
function CrmSettings() {
  const q = useDoor("crm.settings.view");
  return (
    <Page title="CRM Settings" hint="One place for who sees money, your currency, the reasons for lost deals and your work week. Every change is written into your company's record.">
      <Read q={q} isEmpty={() => false} empty="">
        {(d) => (
          <div className="grid gap-ax-4">
            <Money d={d} />
            <Currency d={d} />
            <Rates d={d} />
            <Reasons key={"r" + str(d.saved_at)} d={d} />
            <Week key={"w" + str(d.saved_at)} d={d} />
            {list(d.soon).map((s) => <Box key={str(s.key)} title={str(s.words)} right={<span className="ax-caption rounded-full border border-border px-3 py-1 text-muted-foreground">{str(s.state)}</span>}><p className="max-w-[65ch] text-[14px] text-muted-foreground">Your other business tools beside your CRM, each one only after you connect it yourself.</p></Box>)}
          </div>
        )}
      </Read>
    </Page>
  );
}

function Money({ d }: { d: Row }) {
  const { act, busy, said } = useAct(), may = d.may_change_money_seen === true;
  return (
    <Box title="Who sees money">
      <fieldset className="grid gap-2 md:grid-cols-3" disabled={!may || busy}>
        <legend className="mb-2 max-w-[65ch] text-[14px] text-muted-foreground">{may ? "Amounts leave every CRM page, search and export for the people who may not see them." : "Only the owner can change this."}</legend>
        {WHO_SEES.map(([k, w]) => (
          <label key={k} className={TICK}>
            <input type="radio" name="money-seen" className="size-4 accent-current" checked={d.money_seen === k} onChange={() => void act("crm.settings.save", { money_seen: k }, `Saved. Money is now seen by: ${w.toLowerCase()}.`)} />
            {w}
          </label>
        ))}
      </fieldset>
      <div className="mt-3"><Said said={said} /></div>
    </Box>
  );
}

/** A currency found by its name, its code or its country. */
function Pick({ label, now, may, save }: { label: string; now: string; may: boolean; save: (code: string) => void }) {
  const [on, setOn] = useState(false), [words, setWords] = useState(""), [ask, setAsk] = useState("");
  useEffect(() => { const t = setTimeout(() => setAsk(words.trim()), 250); return () => clearTimeout(t); }, [words]);
  const q = useDoor("crm.currency.find", { q: ask }, on);
  return (
    <div className="min-w-0">
      <div className="flex flex-wrap items-center justify-between gap-2"><p className="text-[14px] text-foreground">{label}: <b>{now}</b></p>{may ? <Btn onClick={() => setOn(!on)}>{on ? "Close" : "Change"}</Btn> : null}</div>
      {on ? (
        <div className="mt-3 grid gap-2">
          <Text label="Find a currency" value={words} set={setWords} max={40} hint="Write a country, a name or a code, such as Pakistan, rupee or PKR." />
          <Read q={q} isEmpty={(x) => !list(x.currencies).length} empty="No currency fits these words.">
            {(x) => <ul className="max-h-64 overflow-y-auto">{list(x.currencies).slice(0, 40).map((c) => <Line key={str(c.code)} title={`${str(c.code)} · ${str(c.name)}`} right={c.code === now ? <span className="ax-caption text-muted-foreground">Chosen</span> : <Btn onClick={() => { save(str(c.code)); setOn(false); }}>Choose</Btn>} />)}</ul>}
          </Read>
        </div>
      ) : null}
    </div>
  );
}

function Currency({ d }: { d: Row }) {
  const { act, said, busy } = useAct(), may = d.may_change === true, bank = typeof d.bank_words === "string", owner = d.may_change_money_seen === true;
  const [words, setWords] = useState(str(d.bank_words));
  useEffect(() => setWords(str(d.bank_words)), [d.bank_words]);
  return (
    <Box title="Currency">
      <div className="grid gap-ax-4 md:grid-cols-2">
        <Pick label="New deals start in" now={str(d.currency)} may={may} save={(c) => void act("crm.money.save", { currency: c }, `Saved. New deals start in ${c}. Deals you have keep their own currency.`)} />
        <Pick label="Totals are shown in" now={str(d.report_currency)} may={may} save={(c) => void act("crm.money.save", { report_currency: c }, `Saved. Totals are shown in ${c}.`)} />
      </div>
      {bank ? (
        <div className="mt-ax-4 grid gap-2">
          <Text label="Your bank details on new invoices" area max={2000} value={words} set={setWords} hint={owner ? "Clients pay straight into this account. A change is told to the owner and every admin." : "Only the owner can change these."} />
          {owner ? <div><Btn strong disabled={busy || words.trim() === str(d.bank_words).trim()} onClick={() => void act("crm.money.save", { bank_words: words }, "Saved. New invoices carry these bank details.")}>Save bank details</Btn></div> : null}
        </div>
      ) : null}
      <div className="mt-3"><Said said={said} /></div>
    </Box>
  );
}

function Rates({ d }: { d: Row }) {
  const { act, said, busy } = useAct(), r = (d.rates ?? {}) as Row, may = r.may_change === true;
  const [cur, setCur] = useState(""), [rate, setRate] = useState("");
  const none = Array.isArray(r.no_rate_yet) ? r.no_rate_yet.map((x) => (typeof x === "string" ? x : str((x as Row)?.currency))).filter(Boolean) : [];
  const names = [...new Set([...none, ...list(r.rates).map((x) => str(x.currency))])].filter((x) => x && x !== "USD");
  return (
    <Box title="Exchange rates for your totals">
      <ul className="mb-3 grid max-w-[75ch] list-disc gap-1 ps-5 text-[14px] text-muted-foreground">{(Array.isArray(r.rule) ? r.rule : []).map((x) => <li key={str(x)}>{str(x)}</li>)}</ul>
      <label className={TICK}><input type="checkbox" className="size-4 accent-current" disabled={!may || busy} checked={r.daily_rates === true} onChange={(e) => void act("crm.settings.save", { daily_rates: e.target.checked }, e.target.checked ? "Saved. The published bank rate is used where you wrote none." : "Saved. Only your own rates are used.")} />Use the published bank rate where we wrote none</label>
      {list(r.rates).length ? <ul className="mt-3">{list(r.rates).map((x) => <Line key={str(x.currency)} title={`${str(x.currency)} · ${str(x.name)}`} note={rateFrom(x)} right={<span className="text-[14px] font-semibold tabular-nums text-foreground">1 USD = {str(x.per_usd)} {str(x.currency)}</span>} />)}</ul> : <p className="mt-3 text-[14px] text-muted-foreground">All your deals are in one currency, so no rate is needed.</p>}
      {none.length ? <p className="mt-3 text-[14px] font-semibold text-foreground">Not in your totals until a rate is written: {none.join(", ")}.</p> : null}
      {may ? (
        <form className="mt-ax-4 grid gap-3" onSubmit={(e) => { e.preventDefault(); void act("crm.rates.set", { currency: cur.trim().toUpperCase(), per_usd: rate.trim() }, `Saved. Your own rate for ${cur.trim().toUpperCase()} is used from now on.`).then((ok) => { if (ok) { setCur(""); setRate(""); } }); }}>
          <Grid>
            <Text label="Currency" value={cur} set={setCur} max={3} hint={names.length ? `For example ${names.slice(0, 4).join(", ")}` : "Its three letters, such as PKR"} />
            <Text label="For 1 US dollar" value={rate} set={setRate} max={24} hint={cur.trim().length === 3 ? `1 USD = ${rate || "…"} ${cur.trim().toUpperCase()}` : "Only the number"} />
          </Grid>
          <div><Btn strong type="submit" disabled={busy || cur.trim().length !== 3 || !(Number(rate) > 0)}>Save our own rate</Btn></div>
        </form>
      ) : null}
      <div className="mt-3"><Said said={said} /></div>
    </Box>
  );
}

function Reasons({ d }: { d: Row }) {
  const { act, said, busy } = useAct(), may = d.may_change === true, was = reasonsOf(d);
  const [l, setL] = useState<Reason[]>(was), [add, setAdd] = useState("");
  const put = (k: string, p: Partial<Reason>) => setL(l.map((r) => (r.key === k ? { ...r, ...p } : r)));
  const same = JSON.stringify(l) === JSON.stringify(was);
  return (
    <Box title="Why deals are lost">
      <p className="mb-3 max-w-[65ch] text-[14px] text-muted-foreground">A deal moves to Lost only with a reason. A reason you switch off stays in your old reports. “Another reason” always stands and asks for a few words.</p>
      <ul className="grid gap-2">
        {l.map((r) => (
          <li key={r.key} className="flex flex-wrap items-center gap-3">
            <label className="ax-tap flex min-h-11 items-center"><input type="checkbox" className="size-4 accent-current" aria-label={`Use “${r.words}”`} checked={r.on} disabled={!may || r.key === "other"} onChange={(e) => put(r.key, { on: e.target.checked })} /></label>
            {may ? <input aria-label="Reason" className="ax-tap min-w-0 flex-1 rounded-[10px] border border-border bg-background/60 px-3 py-2 text-[14px] text-foreground outline-none focus-visible:ring-2 focus-visible:ring-ring" value={r.words} maxLength={60} onChange={(e) => put(r.key, { words: e.target.value })} /> : <span className="text-[14px] text-foreground">{r.words}</span>}
          </li>
        ))}
      </ul>
      {may ? (
        <div className="mt-ax-4 grid gap-3">
          <div className="flex flex-wrap items-end gap-2"><div className="min-w-0 flex-1 basis-56"><Text label="Add a reason of your own" value={add} set={setAdd} max={60} /></div><Btn disabled={add.trim().length < 2 || l.length >= 30} onClick={() => { setL([...l, { key: reasonKey(add, l.map((r) => r.key)), words: add.trim(), on: true, own: true }]); setAdd(""); }}>Add</Btn></div>
          <div><Btn strong disabled={busy || same || !l.some((r) => r.on)} onClick={() => void act("crm.settings.save", { reasons: l.map(({ key, words, on }) => ({ key, words: words.trim(), on })) }, "Saved. This is your list for lost deals.")}>Save reasons</Btn></div>
        </div>
      ) : null}
      <div className="mt-3"><Said said={said} /></div>
    </Box>
  );
}

function Week({ d }: { d: Row }) {
  const { act, said, busy } = useAct(), may = d.may_change === true, was = formOf(d), pipes = usePipelines();
  const [f, setF] = useState<Form>(was);
  const put = <K extends keyof Form>(k: K, v: Form[K]) => setF({ ...f, [k]: v });
  const p = changed(was, f);
  const limit = (pipeline: string, stage: string) => f.limits.find((l) => l.pipeline === pipeline && l.stage === stage)?.days ?? "";
  const setLimit = (pipeline: string, stage: string, days: string) => put("limits", [...f.limits.filter((l) => !(l.pipeline === pipeline && l.stage === stage)), ...(days ? [{ pipeline, stage, days }] : [])]);
  return (
    <Box title="Work week and waiting times">
      <fieldset disabled={!may} className="grid gap-ax-4">
        <div className="flex flex-wrap gap-2" role="group" aria-label="Work days">{WEEK.map(([n, w]) => <label key={n} className={TICK}><input type="checkbox" className="size-4 accent-current" checked={f.work_days.includes(n)} onChange={(e) => put("work_days", e.target.checked ? [...f.work_days, n] : f.work_days.filter((x) => x !== n))} />{w}</label>)}</div>
        <Grid>
          <Text label="Time zone" value={f.zone} set={(v) => put("zone", v)} max={60} hint="Such as Asia/Karachi or Europe/London" />
          <Text label="Work days a deal may stay in a stage" type="number" value={f.stage_days} set={(v) => put("stage_days", v)} hint="1 to 365. After this it counts as stalled." />
          <Text label="Work days without a word from a client" type="number" value={f.quiet_days} set={(v) => put("quiet_days", v)} hint="1 to 180. After this the client counts as quiet." />
          <Text label="Hours a client may wait for an answer" type="number" value={f.wait_hours} set={(v) => put("wait_hours", v)} hint="1 to 720" />
          <Text label="A big deal starts at" type="number" value={f.big_deal} set={(v) => put("big_deal", v)} hint={`In ${str(d.report_currency)}`} />
        </Grid>
        {(pipes.data?.pipelines ?? []).map((pl) => (
          <details key={pl.id} className="rounded-[10px] border border-border p-3">
            <summary className="ax-tap cursor-pointer text-[14px] font-semibold text-foreground">Own days for each stage: {pl.name}</summary>
            <div className="mt-3"><Grid>{pl.stages.filter((s) => s.kind === "open").map((s) => <Text key={s.key} label={s.label} type="number" value={limit(pl.id, s.key)} set={(v) => setLimit(pl.id, s.key, v)} hint={`Empty = ${f.stage_days} work days`} />)}</Grid></div>
          </details>
        ))}
        <div className="grid gap-2">
          <p className="text-[13px] font-semibold text-foreground">Days your company is closed</p>
          {f.holidays.map((h, i) => (
            <div key={i} className="flex flex-wrap items-end gap-2">
              <div className="w-44"><Text label="Day" type="date" value={h.day} set={(v) => put("holidays", f.holidays.map((x, j) => (j === i ? { ...x, day: v } : x)))} /></div>
              <div className="min-w-0 flex-1 basis-40"><Text label="Name" value={h.name} max={60} set={(v) => put("holidays", f.holidays.map((x, j) => (j === i ? { ...x, name: v } : x)))} /></div>
              {may ? <Btn onClick={() => put("holidays", f.holidays.filter((_, j) => j !== i))}>Take away</Btn> : null}
            </div>
          ))}
          {may ? <div><Btn disabled={f.holidays.length >= 120} onClick={() => put("holidays", [...f.holidays, { day: "", name: "" }])}>Add a day</Btn></div> : null}
        </div>
      </fieldset>
      {may ? <div className="mt-ax-4"><Btn strong disabled={busy || !p} onClick={() => { if (p) void act("crm.settings.save", p, "Saved."); }}>Save work week</Btn></div> : null}
      <div className="mt-3"><Said said={said} /></div>
    </Box>
  );
}

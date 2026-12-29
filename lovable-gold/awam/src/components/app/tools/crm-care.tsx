/** The day of a team: the command centre, the client timeline, reminders, calls and notes, support cases, shared mail, search (SQL E291, E292). */
import { Link } from "@tanstack/react-router";
import { useState } from "react";

import { day, list, num, onceId, plain, str, useAct, useDoor, usePack, when, type Row } from "@/lib/tool-doors";
import { rpc } from "@/lib/rpc";
import { isOffline, useWaitingNotes } from "@/lib/waiting-notes";
import { cn } from "@/lib/utils";
import { Box, Btn, Grid, Line, Page, People, Read, Said, Sure, Text } from "./kit";
import { FirstState } from "../FirstState";

const ZONE = () => Intl.DateTimeFormat().resolvedOptions().timeZone || "UTC";
const iso = (v: string) => (v ? new Date(v).toISOString() : null);

/** His 29 Dec 2026 10:40 word: one place where the team sees every deal, mail, call and alert the moment it happens. ANEXOChat joins here; until then one line says so. */
export function Centre() {
  const kinds = [["", "Everything"], ["alert", "Alerts"], ["deal", "Deals"], ["mail", "Mail"], ["call", "Calls"], ["record", "Record"]] as const;
  const [k, setK] = useState(""), { act, said } = useAct(), { has } = usePack();
  const q = useDoor<Row>("crm.center", k ? { kinds: [k] } : {}), a = useDoor<Row>("crm.alerts", {}, has("crm.notifications_inbox_alerts_mentions_rule_triggers_in"));
  const room = (q.data?.room ?? {}) as Row, un = list(a.data?.alerts).filter((x) => !x.read);
  return (
    <Page title="Command centre" hint="Every deal, mail, call and alert of your team in one place, newest first.">
      <Said said={said} />
      {un.length ? <Box title={`For you: ${un.length} new`} right={<Btn onClick={() => void act("crm.alerts", { read: un.map((x) => x.id) }, "All read.")}>Mark all read</Btn>}><ul>{un.slice(0, 20).map((x) => <Line key={str(x.id)} title={str(x.words)} note={when(x.at)} />)}</ul></Box> : null}
      <div className="flex flex-wrap gap-2" role="group" aria-label="Show">{kinds.map(([v, w]) => <button key={w} type="button" aria-pressed={k === v} onClick={() => setK(v)} className={cn("ax-press ax-tap min-h-9 rounded-full border px-3 text-[13px] font-semibold", k === v ? "border-foreground/50 bg-secondary text-foreground" : "border-border text-muted-foreground")}>{w}</button>)}</div>
      <Box title="Now"><Read q={q} isEmpty={(d) => !list(d.items).length} empty="Nothing has happened yet. The first deal, call or shared mail appears here by itself.">
        {(d) => <ul>{list(d.items).map((x, i) => <Line key={i} title={x.kind === "record" ? plain(x.words) : str(x.words) || "(no subject)"} note={[plain(x.kind), str(x.who) || str(x.from), when(x.at)].filter(Boolean).join(" · ")} right={x.thread_id ? <Link to="/app/mail" className="ax-tap text-[13px] font-semibold text-foreground underline">Open mail</Link> : x.deal_id ? <Link to="/app/crm/pipeline" className="ax-tap text-[13px] font-semibold text-foreground underline">Open deals</Link> : null} />)}</ul>}</Read></Box>
      {room.name ? <Box title={str(room.name)} right={<span className="ax-caption rounded-full border border-border px-3 py-1 font-semibold text-foreground">{plain(room.state)}</span>}><p className="max-w-[65ch] text-[14px] text-muted-foreground">Your team talks right here, next to the deal: {((room.will_hold as string[]) ?? []).join(", ")}.</p></Box> : null}
    </Page>
  );
}

export function Timeline() {
  const { act, busy, said, tell } = useAct(), { has } = usePack();
  const [mail, setMail] = useState(""), [who, setWho] = useState(""), [kinds, setKinds] = useState<string[]>([]), [note, setNote] = useState(""), [c, setC] = useState<Row>({ outcome: "answered", direction: "out" });
  const q = useDoor<Row>("crm.timeline.all", { email: who, kinds, limit: 100 }, !!who), all = (q.data?.kinds as string[]) ?? [];
  const s = useDoor<Row>("crm.sealed.get", { email: who }, !!who && has("crm.field_level_permissions_hide_sensitive_fields_by")), [f, setF] = useState<Row | null>(null);
  const dom = who.split("@")[1] ?? "", co = useDoor<Row>("crm.company.details", { domain: dom }, !!dom), cd = (co.data?.details ?? {}) as Row;
  const w = useWaitingNotes((n) => tell({ ok: true, words: n === 1 ? "The waiting note was sent." : `${n} waiting notes were sent.` }));
  const addNote = async () => {
    const n = { client_id: onceId(), email: who, body: note, written_at: new Date().toISOString() };
    try { await rpc("crm.notes.add", n); tell({ ok: true, words: "The note is kept." }); }
    catch (e) {
      if (!isOffline(e)) return tell({ ok: false, words: e instanceof Error ? e.message : "This could not be done right now. Please try again." });
      if (!w.keep(n)) return tell({ ok: false, words: "You are offline and this device could not keep the note. Please copy it." });
      tell({ ok: true, words: "You are offline. The note waits on this device." });
    }
    setNote("");
  };
  return (
    <Page title="Client timeline" hint="Every mail, note, call, quote, invoice and case of one client, in one line of time.">
      <Said said={said} />
      <Box><form className="grid items-end gap-3 sm:grid-cols-[1fr_auto]" onSubmit={(e) => { e.preventDefault(); setWho(mail.trim().toLowerCase()); }}><Text label="Client's email" type="email" value={mail} set={setMail} max={254} /><Btn strong type="submit">Show</Btn></form></Box>
      {who ? <>
        <Box title="Add a note or a call"><div className="grid gap-3"><Text label="Note" area value={note} set={setNote} max={8000} hint="Write @ and the email of a colleague to tell him." /><div><Btn strong disabled={busy || !note.trim()} onClick={() => void addNote()}>Add note</Btn></div>
          {w.notes.length ? <div className="grid gap-2" data-waiting=""><p role="status" className="text-[13px] font-semibold text-foreground">{w.notes.length === 1 ? "1 note waits on this device. It is sent when you are online." : `${w.notes.length} notes wait on this device. They are sent when you are online.`}</p><ul>{w.notes.map((x) => <Line key={x.client_id} title={x.body} note={`${x.email} · ${when(x.written_at)}`} right={<Sure ask="Delete this note?" yes="Delete it" onYes={() => w.drop(x.client_id)}>Delete</Sure>} />)}</ul><div><Btn onClick={() => void w.send()}>Send now</Btn></div></div> : null}
          <Grid><Text label="Call" value={str(c.direction)} set={(v) => setC({ ...c, direction: v })} options={[["out", "I called"], ["in", "The client called"]]} /><Text label="Result" value={str(c.outcome)} set={(v) => setC({ ...c, outcome: v })} options={[["answered", "We spoke"], ["no_answer", "No answer"], ["voicemail", "Voice message"], ["busy", "Busy"], ["wrong_number", "Wrong number"]]} /><Text label="Minutes" value={str(c.minutes)} set={(v) => setC({ ...c, minutes: v })} max={4} /></Grid>
          <Grid><Text label="What was said" value={str(c.said)} set={(v) => setC({ ...c, said: v })} max={4000} /><Text label="Next step" value={str(c.next_step)} set={(v) => setC({ ...c, next_step: v })} max={500} /></Grid><div><Btn strong disabled={busy} onClick={() => void act("crm.calls.log", { client_id: onceId(), email: who, ...c }, "The call is kept.").then((x) => x && setC({ outcome: "answered", direction: "out" }))}>Add call</Btn></div></div></Box>
        {has("crm.field_level_permissions_hide_sensitive_fields_by") ? <Box title="Sealed details" right={<Btn onClick={() => setF(f ? null : {})}>{f ? "Close" : "Add"}</Btn>}>{f ? <div className="mb-3 grid gap-3"><Grid><Text label="Name, for example iban" value={str(f.field)} set={(v) => setF({ ...f, field: v })} max={30} /><Text label="Value" value={str(f.value)} set={(v) => setF({ ...f, value: v })} max={4000} /></Grid><div><Btn strong disabled={busy} onClick={() => void act("crm.sealed.set", { email: who, field: str(f.field).trim().toLowerCase(), value: str(f.value) }, "The detail is sealed.").then((x) => x && setF(null))}>Seal it</Btn></div></div> : null}
          <Read q={s} isEmpty={(d) => !list(d.fields).length} empty="Nothing is sealed for this client. Only managers can read what you seal, and every reading is written down.">{(d) => <ul>{list(d.fields).map((x) => <Line key={str(x.field)} title={plain(x.field)} note={`${str(x.by)} · ${when(x.at)}`} right={<span className="select-all text-[13px] text-foreground">{x.opened ? str(x.value) : "Can not be opened"}</span>} />)}</ul>}</Read></Box> : null}
        {cd.domain ? <Box title={str(cd.name) || str(cd.title) || dom}><ul data-company="">{([["Industry", cd.industry], ["People", cd.size], ["Place", cd.place], ["Phone", cd.phone], ["What they do", cd.about]] as const).filter(([, v]) => str(v)).map(([k, v]) => <Line key={k} title={k} right={<span className="max-w-[46ch] text-end text-[13px] text-foreground">{str(v)}</span>} />)}</ul><p className="mt-2 text-[13px] text-muted-foreground">From the company's own website, read on {day(cd.read_at)}.</p></Box> : null}
        <Box title={who} right={<div className="flex flex-wrap gap-2">{all.map((k) => <button key={k} type="button" aria-pressed={kinds.includes(k)} onClick={() => setKinds(kinds.includes(k) ? kinds.filter((x) => x !== k) : [...kinds, k])} className={cn("ax-press ax-tap min-h-8 rounded-full border px-3 text-[12px] font-semibold", kinds.includes(k) ? "border-foreground/50 bg-secondary text-foreground" : "border-border text-muted-foreground")}>{plain(k)}</button>)}</div>}>
          <Read q={q} isEmpty={(d) => !list(d.timeline).length} empty={<FirstState title="Nothing yet with this client" hint="Mail, calls, notes, quotes and deals of this client will stand here in time order." />}>{(d) => <ul>{list(d.timeline).map((x, i) => <Line key={i} title={str(x.title) || plain(x.kind)} note={[plain(x.kind), plain(x.note), str(x.who), when(x.at)].filter(Boolean).join(" · ")} />)}</ul>}</Read></Box>
      </> : null}
    </Page>
  );
}

export function Reminders() {
  const { act, busy, said } = useAct(), { has } = usePack(), q = useDoor<Row>("crm.reminders"), g = useDoor<Row>("crm.digest", {}, has("crm.daily_email_digest_of_your_pipeline_and"));
  const [f, set] = useState<Row>({}), m = (g.data?.daily_mail ?? {}) as Row;
  const days = new Map<string, Row[]>(); for (const x of list(q.data?.items)) { const k = new Date(str(x.at)).toLocaleDateString(undefined, { weekday: "long", day: "numeric", month: "long" }); days.set(k, [...(days.get(k) ?? []), x]); }
  return (
    <Page title="Reminders" hint="Your follow-ups and the next step of every deal you own, day by day.">
      <Said said={said} />
      <Box title="New reminder"><div className="grid gap-3"><Grid><Text label="What" value={str(f.words)} set={(v) => set({ ...f, words: v })} max={300} /><Text label="Client's email" type="email" value={str(f.email)} set={(v) => set({ ...f, email: v })} max={254} /><Text label="When" type="datetime-local" value={str(f.due)} set={(v) => set({ ...f, due: v })} /></Grid><div><Btn strong disabled={busy} onClick={() => void act("crm.reminders", { words: str(f.words), email: str(f.email), due_at: iso(str(f.due)) }, "You will be reminded.").then((x) => x && set({}))}>Remind me</Btn></div></div></Box>
      <Box title="Coming up"><Read q={q} isEmpty={(d) => !list(d.items).length} empty={<FirstState title="Nothing to follow up yet" hint="Add a reminder above, or give a deal a next step." />}>{() => <div className="grid gap-4">{[...days].map(([k, xs]) => <div key={k}><h3 className="ax-caption mb-1 font-bold text-muted-foreground">{k}</h3><ul>{xs.map((x) => <Line key={str(x.kind) + str(x.id)} title={str(x.words)} note={[plain(x.kind), str(x.email), when(x.at), x.done ? "done" : ""].filter(Boolean).join(" · ")} right={x.kind === "reminder" && !x.done ? <Btn onClick={() => void act("crm.reminders", { done: x.id }, "Done.")}>Done</Btn> : null} />)}</ul></div>)}</div>}</Read></Box>
      {has("crm.daily_email_digest_of_your_pipeline_and") ? <Box title="Daily email"><div className="flex flex-wrap items-end gap-3"><div className="w-40"><Text label="Hour" value={str(f.hour ?? m.hour ?? 8)} set={(v) => set({ ...f, hour: v })} options={Array.from({ length: 24 }, (_, i) => [String(i), `${String(i).padStart(2, "0")}:00`] as const)} /></div><Btn strong disabled={busy} onClick={() => void act("crm.digest", { is_on: "true", hour: str(f.hour ?? m.hour ?? 8), tz: ZONE() }, "Your deals and tasks come by email every day.")}>{m.is_on ? "Save" : "Turn on"}</Btn>{m.is_on ? <Btn onClick={() => void act("crm.digest", { is_on: "false", hour: str(m.hour), tz: str(m.tz) }, "The daily email is off.")}>Turn off</Btn> : null}</div></Box> : null}
    </Page>
  );
}

export function Cases() {
  const { act, busy, said } = useAct(), q = useDoor<Row>("crm.tickets.list"), [id, setId] = useState(""), one = useDoor<Row>("crm.tickets.list", { id }, !!id);
  const [f, set] = useState<Row | null>(null), [b, setB] = useState(""), [ins, setIns] = useState("answer"), t = list(one.data?.tickets)[0];
  const send = (x: Row, w: string) => void act("crm.tickets.save", { id, ...x }, w).then((y) => y && setB(""));
  return (
    <Page title="Support cases" hint="A question of a client with a number, an owner and a clock. The client answers on his own page." action={<Btn strong onClick={() => set({})}>New case</Btn>}>
      <Said said={said} />
      {f ? <Box title="New case" right={<Btn onClick={() => set(null)}>Close</Btn>}><div className="grid gap-3"><Grid><Text label="Client's email" type="email" value={str(f.email)} set={(v) => set({ ...f, email: v })} max={254} /><Text label="Subject" value={str(f.subject)} set={(v) => set({ ...f, subject: v })} max={200} /><Text label="Owner's email" type="email" value={str(f.owner)} set={(v) => set({ ...f, owner: v })} max={254} /></Grid><People words="Owner" add={(e) => set({ ...f, owner: e })} /><Text label="What it is about" area value={str(f.body)} set={(v) => set({ ...f, body: v })} max={8000} /><div><Btn strong disabled={busy} onClick={() => void act("crm.tickets.save", { ...f }, "The case is open.").then((x) => x && set(null))}>Open case</Btn></div></div></Box> : null}
      {id && t ? <Box title={`Case ${str(t.no)}: ${str(t.subject)}`} right={<Btn onClick={() => setId("")}>Close</Btn>}>
        <p className="ax-caption mb-2 text-muted-foreground">{[str(t.email), plain(t.state), str(t.owner) || "No owner", t.late ? "Late" : t.due_at && !t.first_answer_at ? `answer until ${when(t.due_at)}` : ""].filter(Boolean).join(" · ")}</p>
        <ul>{list(one.data?.lines).map((x, i) => <Line key={i} title={<span className="whitespace-pre-wrap font-normal">{str(x.body)}</span>} note={`${x.side === "inside" ? "Inside note" : x.side === "customer" ? "Client" : "Your team"} · ${str(x.author)} · ${when(x.at)}`} />)}</ul>
        <div className="mt-3 grid gap-3"><Text label="Write" value={ins} set={setIns} options={[["answer", "An answer to the client"], ["inside", "An inside note, never sent"]]} /><Text label={ins === "inside" ? "Inside note" : "Answer"} area value={b} set={setB} max={8000} /><div className="flex flex-wrap gap-2"><Btn strong disabled={busy || !b.trim()} onClick={() => send({ body: b, inside: ins === "inside" }, ins === "inside" ? "The note is kept inside." : "The answer is on its way.")}>{ins === "inside" ? "Keep note" : "Send answer"}</Btn>{t.state === "closed" ? <Btn onClick={() => send({ state: "open" }, "The case is open again.")}>Open again</Btn> : <Btn onClick={() => send({ state: "closed" }, "The case is closed.")}>Close case</Btn>}</div></div>
      </Box> : null}
      <Box title="Your cases"><Read q={q} isEmpty={(d) => !list(d.tickets).length} empty={<FirstState title="Your support cases will appear here" hint="A client can open one on their own page, or you open one here." primaryCta={{ label: "New case", action: () => set({}) }} />}>{(d) => <ul>{list(d.tickets).map((x) => <Line key={str(x.id)} title={`${str(x.no)}. ${str(x.subject)}`} note={[str(x.email), plain(x.state), str(x.owner) || "No owner", when(x.opened_at)].join(" · ")} right={<>{x.late ? <b className="text-danger">Late</b> : null}<Btn onClick={() => setId(str(x.id))}>Open</Btn></>} />)}</ul>}</Read></Box>
    </Page>
  );
}

export function SharedMail() {
  const { act, busy, said } = useAct(), [a, setA] = useState(""), q = useDoor<Row>("crm.inbox.list", a ? { address: a } : {}), [w, setW] = useState<Record<string, string>>({});
  return (
    <Page title="Shared inbox" hint="Mail to an address of the whole team, each with one owner, so nobody answers twice and nothing is left.">
      <Said said={said} />
      {list(q.data?.addresses).length > 1 ? <Text label="Address" value={a} set={setA} options={[["", "All addresses"], ...list(q.data?.addresses).map((x) => [str(x.address), str(x.address)] as const)]} /> : null}
      <Box title="Waiting mail"><Read q={q} isEmpty={(d) => !list(d.mails).length} empty={list(q.data?.addresses).length ? "The shared inbox is empty." : "No address is shared yet. A manager shares one under Teams and turns."}>
        {(d) => <ul>{list(d.mails).map((x) => <Line key={str(x.id)} title={str(x.subject) || "(no subject)"} note={[str(x.from_name) || str(x.from_address), str(x.address), when(x.last_message_at), x.owner ? `owner ${str(x.owner)}` : "nobody yet"].join(" · ")} right={<><input aria-label="Give to, email" placeholder="colleague's email" className="ax-tap min-h-9 w-48 rounded-[10px] border border-border bg-background/60 px-3 text-[13px] text-foreground" value={w[str(x.id)] ?? ""} onChange={(e) => setW({ ...w, [str(x.id)]: e.target.value })} /><Btn strong disabled={busy || !w[str(x.id)]} onClick={() => void act("crm.inbox.assign", { thread_id: x.id, owner: w[str(x.id)], version: num(x.version) ?? 0 }, "Given. Your colleague is told.")}>Give</Btn><Btn onClick={() => void act("crm.leadFromMail", { thread_id: x.id }, "The sender is a lead now.")}>Make a lead</Btn></>} />)}</ul>}</Read></Box>
    </Page>
  );
}

export function Search() {
  const [t, setT] = useState(""), [q, setQ] = useState(""), d = useDoor<Row>("crm.search", { q }, q.length >= 2);
  const part = (name: string, xs: Row[], line: (x: Row) => [string, string]) => (xs.length ? <Box key={name} title={name}><ul>{xs.map((x, i) => { const [a, b] = line(x); return <Line key={i} title={a} note={b} />; })}</ul></Box> : null);
  return (
    <Page title="Search" hint="Clients, deals, notes and the subject of your own and shared mail, in one search.">
      <Box><form className="grid items-end gap-3 sm:grid-cols-[1fr_auto]" onSubmit={(e) => { e.preventDefault(); setQ(t.trim()); }}><Text label="Look for" value={t} set={setT} max={100} /><Btn strong type="submit">Search</Btn></form></Box>
      {q.length >= 2 ? <Read q={d} isEmpty={(r) => !["contacts", "deals", "notes", "mails"].some((k) => list(r[k]).length)} empty={`Nothing found for "${q}".`}>{(r) => <>{part("Clients", list(r.contacts), (x) => [str(x.name) || str(x.email), str(x.email)])}{part("Deals", list(r.deals), (x) => [str(x.title), [str(x.company), plain(x.stage)].filter(Boolean).join(" · ")])}{part("Notes", list(r.notes), (x) => [str(x.words), [str(x.by), str(x.email)].filter(Boolean).join(" · ")])}{part("Mail", list(r.mails), (x) => [str(x.subject) || "(no subject)", `${str(x.from)} · ${when(x.at)}`])}</>}</Read> : null}
    </Page>
  );
}

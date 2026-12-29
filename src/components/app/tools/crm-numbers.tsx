/** The numbers of a company and the tools around the pipeline: reports, saved views, export, forms, own objects, who sees what (SQL E291, E292). */
import { Link } from "@tanstack/react-router";
import { useState } from "react";

import { rpc } from "@/lib/rpc";
import { usePipelines, useFieldDefs } from "@/lib/crm-setup";
import { cash, list, monthWords, num, plain, str, useAct, useDoor, usePack, when, type Row } from "@/lib/tool-doors";
import { FIELDS, Tests, type Test } from "./crm-follow";
import { Bars, Box, Btn, Grid, Line, Page, People, Read, Said, Sure, Text } from "./kit";
import { FirstState } from "../FirstState";
import { Fresh } from "../crm/Fresh";

const SPAN = [["30", "Last 30 days"], ["90", "Last 90 days"], ["365", "Last year"]] as const;
const Num = ({ name, value }: { name: string; value: string }) => <div className="min-w-0"><p className="ax-caption text-muted-foreground">{name}</p><p className="mt-1 break-words text-[22px] font-bold tabular-nums text-foreground">{value}</p></div>;

export function Numbers() {
  const { has } = usePack(), [d, setD] = useState("90"), F = has("crm.forecast_view_expected_revenue_by_month_per"), B = has("crm.sales_leaderboard_calls_emails_deals_won_per");
  const s = useDoor<Row>("crm.report.sales", { days: Number(d) }), f = useDoor<Row>("crm.report.forecast", {}, F), l = useDoor<Row>("crm.report.leaders", { days: Number(d) }, B);
  return (
    <Page title="Numbers" hint="Worked out from your own deals, quotes and invoices. Money of different currencies is never added together." action={<div className="w-44"><Text label="Time" value={d} set={setD} options={SPAN} /></div>}>
      <Fresh at={s.dataUpdatedAt} busy={s.isFetching} refresh={() => { void s.refetch(); if (F) void f.refetch(); if (B) void l.refetch(); }} />
      <Box title="Deals"><Read q={s} isEmpty={(x) => !list(x.money).length && !num(x.won) && !num(x.lost)} empty={<FirstState title="Your numbers will appear here" hint="They are worked out as your deals move." />}>
        {(x) => <div className="grid gap-5">{list(x.money).map((m) => <div key={str(m.currency)} className="grid grid-cols-2 gap-4 lg:grid-cols-4"><Num name={`Open, ${str(m.currency)}`} value={cash(m.open_value, m.currency)} /><Num name="Weighted by chance" value={cash(m.weighted, m.currency)} /><Num name="Won" value={cash(m.won, m.currency)} />{has("crm.revenue_dashboard_mrr_win_rate_average_deal") ? <><Num name="Average won deal" value={m.average == null ? "Not yet" : cash(m.average, m.currency)} /><Num name="Comes in every month" value={(x.monthly as Row)?.[str(m.currency)] != null ? cash((x.monthly as Row)[str(m.currency)], m.currency) : "Nothing repeats yet"} /></> : null}</div>)}
          <div className="grid grid-cols-2 gap-4 lg:grid-cols-4"><Num name="Deals won" value={str(x.won)} /><Num name="Deals lost" value={str(x.lost)} />{has("crm.revenue_dashboard_mrr_win_rate_average_deal") ? <Num name="Win rate" value={x.win_rate == null ? "Not yet" : `${str(x.win_rate)}%`} /> : null}</div></div>}</Read></Box>
      {has("crm.pipeline_conversion_report_where_deals_stall") ? <Box title="Where deals stand still"><Read q={s} isEmpty={(x) => !list(x.stages).length} empty="No open deal yet.">{(x) => <Bars words="Days without a change, by stage" rows={list(x.stages).map((y) => ({ name: `${plain(y.stage)} (${str(y.deals)})`, n: num(y.idle_days) ?? 0, shown: `${str(y.idle_days)} days` }))} />}</Read></Box> : null}
      {F ? <Box title="Expected by month"><Read q={f} isEmpty={(x) => !list(x.months).length} empty="No open deal yet. Give a deal a day and it appears in its month.">{(x) => <div className="grid gap-5">{[...new Set(list(x.months).map((m) => str(m.currency)))].map((c) => <Bars key={c} words={`Expected in ${c}`} rows={list(x.months).filter((m) => m.currency === c).map((m) => ({ name: monthWords(m.month) || "No day set", n: num(m.expected) ?? 0, shown: cash(m.expected, c) }))} />)}{list(x.teams).length ? <div><h3 className="mb-2 text-[13px] font-bold text-foreground">By team</h3><ul>{list(x.teams).map((t, i) => <Line key={i} title={plain(t.team)} right={<b className="text-foreground">{cash(t.expected, t.currency)}</b>} />)}</ul></div> : null}</div>}</Read></Box> : null}
      {B ? <Box title="Your people"><Read q={l} isEmpty={(x) => !list(x.people).length} empty="Nobody has a call, a mail or a won deal in this time.">{(x) => <ul>{list(x.people).map((p) => <Line key={str(p.person)} title={str(p.name) || str(p.person)} note={`${str(p.calls)} calls · ${str(p.mails)} mails · ${str(p.signed)} quotes signed`} right={<b className="text-foreground">{str(p.won)} won</b>} />)}</ul>}</Read></Box> : null}
    </Page>
  );
}

const WHAT = [["deals", "Deals"], ["leads", "Leads"], ["calls", "Calls"], ["quotes", "Quotes"], ["invoices", "Invoices"], ["tickets", "Support cases"]] as const;
const BY = [["state", "Stage or state"], ["owner", "Owner"], ["month", "Month"], ["source", "Source"]] as const;
export function Reports() {
  const { act, busy, said } = useAct(), { has } = usePack(), q = useDoor<Row>("crm.reports.list");
  const [f, set] = useState<Row | null>(null), def = (f?.def ?? {}) as Row, D = (k: string) => (v: string) => set({ ...f, def: { ...def, [k]: v } });
  const r = useDoor<Row>("crm.reports.run", { def }, !!f && !!def.what);
  const drop = (e: React.DragEvent, k: string) => { e.preventDefault(); const v = e.dataTransfer.getData("text/plain"); const [z, w] = v.split(":"); if (z === k && w) D(k)(w); };
  const slot = (k: "what" | "group", name: string, opts: readonly (readonly [string, string])[]) => <div onDragOver={(e) => e.preventDefault()} onDrop={(e) => drop(e, k)} className="grid gap-2 rounded-[12px] border border-dashed border-border p-3"><Text label={name} value={str(def[k])} set={D(k)} options={opts} /><div className="flex flex-wrap gap-1.5">{opts.map(([v, w]) => <span key={v} draggable onDragStart={(e) => e.dataTransfer.setData("text/plain", `${k}:${v}`)} className="cursor-grab rounded-full border border-border px-2.5 py-1 text-[12px] text-foreground">{w}</span>)}</div></div>;
  return (
    <Page title="Own reports" hint="Drag what you want to count and how to group it. Save it, and it is worked out again every time you open it." action={<Btn strong onClick={() => set({ def: { what: "deals", group: "state", measure: "count", days: "90" } })}>New report</Btn>}>
      <Said said={said} />
      {f ? <Box title={f.id ? str(f.name) : "New report"} right={<Btn onClick={() => set(null)}>Close</Btn>}><div className="grid gap-3"><div className="grid gap-3 md:grid-cols-2">{slot("what", "Count", WHAT)}{slot("group", "Group by", BY.filter((x) => x[0] !== "source" || def.what === "deals" || def.what === "leads"))}</div>
        <Grid><Text label="Show" value={str(def.measure)} set={D("measure")} options={["deals", "quotes", "invoices"].includes(str(def.what)) ? [["count", "How many"], ["value", "How much money"]] : [["count", "How many"]]} /><Text label="Days back" value={str(def.days)} set={D("days")} max={4} /><Text label="Name" value={str(f.name)} set={(v) => set({ ...f, name: v })} max={80} /></Grid>
        {has("crm.scheduled_reports_management_gets_numbers_by_email") ? <Text label="Email it every Monday to" value={str(f.to)} set={(v) => set({ ...f, to: v })} max={4000} hint="People of your company, with a comma between them. Leave empty for nobody." /> : null}{has("crm.scheduled_reports_management_gets_numbers_by_email") ? <People add={(e) => set({ ...f, to: [...str(f.to).split(/[\s,;]+/).filter((x) => x && x !== e), e].join(", ") })} /> : null}
        <Read q={r} isEmpty={(x) => !list(x.rows).length} empty="Nothing to count in this time.">{(x) => <Bars words="Your report" rows={list(x.rows).map((y) => { const n = num(y.number) ?? 0; return { name: monthWords(y.name) || plain(y.name) || "None", n, shown: def.measure === "value" ? cash(n, y.currency) : str(n) }; })} />}</Read>
        <div className="flex gap-2"><Btn strong disabled={busy} onClick={() => void act("crm.reports.save", { id: f.id ?? null, name: str(f.name), def, monday_to: str(f.to).split(/[\s,;]+/).filter(Boolean), tz: Intl.DateTimeFormat().resolvedOptions().timeZone || "UTC" }, "The report is saved.").then((x) => x && set(null))}>Save</Btn>{f.id ? <Sure ask="Remove this report?" yes="Remove it" onYes={() => void act("crm.reports.save", { id: f.id, delete: true }, "The report is removed.").then((x) => x && set(null))}>Remove</Sure> : null}</div></div></Box> : null}
      <Box title="Saved reports"><Read q={q} isEmpty={(d) => !list(d.reports).length} empty={<FirstState title="Your own reports will appear here" hint="Choose what to count, save it, and it is worked out again each time." primaryCta={{ label: "New report", action: () => set({ def: { what: "deals", group: "state", measure: "count", days: "90" } }) }} />}>{(d) => <ul>{list(d.reports).map((x) => <Line key={str(x.id)} title={str(x.name)} note={`${str(x.owner)}${((x.monday_to as string[]) ?? []).length ? ` · every Monday to ${(x.monday_to as string[]).join(", ")}` : ""}`} right={<Btn onClick={() => set({ ...x, to: ((x.monday_to as string[]) ?? []).join(", ") })}>Open</Btn>} />)}</ul>}</Read></Box>
    </Page>
  );
}

export function Views() {
  const { act, busy, said } = useAct(), q = useDoor<Row>("crm.views"), [t, setT] = useState<Test[]>([]), [sort, setSort] = useState("updated"), [name, setName] = useState(""), [share, setShare] = useState("no"), [run, setRun] = useState<Row | null>(null);
  const r = useDoor<Row>("crm.views", run ?? {}, !!run);
  return (
    <Page title="Saved views" hint="Filter your deals by any field, keep the filter under a name, and share it with your team.">
      <Said said={said} />
      <Box title="Filter"><div className="grid gap-3"><Tests tests={t} set={setT} fields={FIELDS.filter((x) => ["stage", "owner", "company", "name", "value", "last_days"].includes(x[0]))} /><Grid><Text label="Order" value={sort} set={setSort} options={[["updated", "Last change first"], ["value", "Highest value first"], ["next", "Next step first"], ["title", "By name"]]} /><Text label="Keep it as" value={name} set={setName} max={80} /><Text label="Team sees it" value={share} set={setShare} options={[["no", "Only me"], ["yes", "My team"]]} /></Grid><div className="flex gap-2"><Btn strong onClick={() => setRun({ tests: t, sort })}>Show deals</Btn><Btn disabled={busy || !name.trim()} onClick={() => void act("crm.views", { tests: t, sort, name, shared: share === "yes" }, "The view is kept.").then((x) => x && setName(""))}>Keep view</Btn></div></div></Box>
      <Box title="Your views"><Read q={q} isEmpty={(d) => !list(d.views).length} empty={<FirstState title="Your saved views will appear here" hint="Choose a filter above and press Keep view." />}>{(d) => <ul>{list(d.views).map((x) => <Line key={str(x.id)} title={str(x.name)} note={x.mine ? (x.shared ? "Yours, shared" : "Only yours") : "Shared by a colleague"} right={<><Btn onClick={() => setRun({ open: x.id })}>Show</Btn>{x.mine ? <Sure ask="Remove it?" yes="Remove" onYes={() => void act("crm.views", { delete: x.id }, "The view is removed.")}>Remove</Sure> : null}</>} />)}</ul>}</Read></Box>
      {run ? <Box title="Deals"><Read q={r} isEmpty={(d) => !list(d.deals).length} empty="No deal fits.">{(d) => <ul>{list(d.deals).map((x) => <Line key={str(x.id)} title={str(x.title)} note={[str(x.company), plain(x.stage), str(x.owner), when(x.updated_at)].filter(Boolean).join(" · ")} right={x.value != null ? <b className="tabular-nums text-foreground">{cash(x.value, x.currency)}</b> : null} />)}</ul>}</Read></Box> : null}
    </Page>
  );
}

export function Export() {
  const [busy, setBusy] = useState(""), [said, setSaid] = useState<{ ok: boolean; words: string } | null>(null), h = useDoor<Row>("crm.hygiene");
  const take = async (what: string, name: string) => {
    setBusy(what); setSaid(null);
    try {
      let t = "", after: string | null = null, n = 0;
      for (let i = 0; i < 400; i++) { const x: Row = await rpc<Row>("crm.export", after ? { what, after } : { what }); t += str(x.csv); n += num(x.rows) ?? 0; after = str(x.next) || null; if (!after) break; }
      const a = document.createElement("a"); a.href = URL.createObjectURL(new Blob(["\ufeff" + t], { type: "text/csv;charset=utf-8" })); a.download = `${what}.csv`; a.click(); setTimeout(() => URL.revokeObjectURL(a.href), 10_000);
      setSaid({ ok: true, words: after ? `The first ${n} lines of ${name} are in the file. There are more: please use the API for the rest.` : `${n} lines of ${name} are in the file.` });
    } catch (e) { setSaid({ ok: false, words: e instanceof Error ? e.message : "The file could not be made." }); } finally { setBusy(""); }
  };
  return (
    <Page title="Export and tidiness" hint="Take your clients, deals and work out as a table, any time. Every export is written down.">
      <Said said={said} />
      <Box title="Take it out"><div className="flex flex-wrap gap-2">{[["contacts", "Clients"], ["deals", "Deals"], ["activity", "Activity"], ["leads", "Leads"]].map(([w, n]) => <Btn key={w} strong disabled={!!busy} onClick={() => void take(w, n.toLowerCase())}>{busy === w ? "Making the file…" : n}</Btn>)}</div></Box>
      <Box title="How tidy your records are"><Read q={h} isEmpty={(d) => d.score == null} empty="No client yet. The score starts with the first one.">{(d) => <div className="grid gap-3"><p className="text-[28px] font-bold text-foreground">{str(d.score)} <span className="text-[14px] font-normal text-muted-foreground">of 100, {str(d.people)} people</span></p><ul>{list(d.why).filter((x) => num(x.people)).map((x) => <Line key={str(x.what)} title={plain(x.what)} right={<b className="text-foreground">{str(x.people)}</b>} />)}</ul></div>}</Read></Box>
    </Page>
  );
}

export function Forms() {
  const { act, busy, said } = useAct(), q = useDoor<Row>("crm.form.answer"), [f, set] = useState<Row | null>(null), [em, setEm] = useState(""), e = useDoor<Row>("crm.form.embed", { form_id: em }, !!em);
  return (
    <Page title="Web forms" hint="How many people opened and sent each form, the answer they get, and the line for your own website." action={<Link to="/app/crm/setup" className="ax-press ax-tap inline-flex min-h-9 items-center rounded-[10px] border border-border px-3 text-[13px] font-semibold text-foreground">Build a form</Link>}>
      <Said said={said} />
      {f ? <Box title={`Automatic answer of ${str(f.name)}`} right={<Btn onClick={() => set(null)}>Close</Btn>}><div className="grid gap-3"><Grid><Text label="Subject" value={str(f.subject)} set={(v) => set({ ...f, subject: v })} max={200} /><Text label="On" value={f.on === false ? "no" : "yes"} set={(v) => set({ ...f, on: v === "yes" })} options={[["yes", "Yes"], ["no", "No"]]} /></Grid><Text label="Text" area value={str(f.body)} set={(v) => set({ ...f, body: v })} max={5000} /><div><Btn strong disabled={busy} onClick={() => void act("crm.form.answer", { form_id: f.id, subject: str(f.subject), body: str(f.body), is_on: f.on !== false }, "The answer is saved.").then((x) => x && set(null))}>Save</Btn></div></div></Box> : null}
      <Box title="Your forms"><Read q={q} isEmpty={(d) => !list(d.forms).length} empty={<FirstState title="Your web forms will appear here" hint="Build one under Setup and put it on your site." primaryCta={{ label: "Build your first form", action: () => window.location.assign("/app/crm/setup") }} />}>{(d) => <ul>{list(d.forms).map((x) => { const a = (x.answer ?? {}) as Row; return <Line key={str(x.id)} title={str(x.name)} note={`${str(x.views)} opened · ${str(x.sent)} sent · ${x.percent == null ? "no share yet" : `${str(x.percent)}%`}${x.active === false ? " · paused" : ""}`} right={<><Btn onClick={() => set({ ...x, subject: a.subject, body: a.body, on: a.is_on })}>{a.subject ? "Change answer" : "Add answer"}</Btn><Btn onClick={() => setEm(em === x.id ? "" : str(x.id))}>Put on my site</Btn></>}>{em === x.id && e.data ? <pre className="mt-2 select-all overflow-x-auto rounded-[10px] border border-border p-3 text-[12px] text-foreground">{`<iframe src="https://anexomail.com/rpc/crm.form.page?f=${str(e.data.slug)}" title="${str(e.data.name).replace(/"/g, "&quot;")}" width="100%" height="520" style="border:0"></iframe>`}</pre> : null}</Line>; })}</ul>}</Read></Box>
    </Page>
  );
}

const KINDS = [["text", "Text"], ["number", "Number"], ["date", "Date"], ["yesno", "Yes or no"]] as const;
const key = (s: string) => s.toLowerCase().replace(/[^a-z0-9]+/g, "_").replace(/^[^a-z]+|_+$/g, "").slice(0, 26);
/** A label in any language is fine; the stored key is made here and is never the same twice. */
export const fieldKeys = (labels: string[]) => { const seen = new Set<string>(); return labels.map((l, i) => { const b = key(l) || `field_${i + 1}`; let k = b, n = 2; while (seen.has(k)) k = `${b}_${n++}`; seen.add(k); return k; }); };
export const fieldTrouble = (name: string, labels: string[]) => { const t = labels.map((l) => l.trim().toLowerCase()); return !name.trim() ? "Give the object a name." : t.some((l) => !l) ? "Give every field a name." : new Set(t).size !== t.length ? "Two fields have the same name. Please change one." : ""; };
export function Objects() {
  const { act, busy, said } = useAct(), q = useDoor<Row>("crm.objects"), [id, setId] = useState(""), one = useDoor<Row>("crm.objects", { object_id: id }, !!id);
  const [wrong, setWrong] = useState(""), [f, set] = useState<Row | null>(null), [fs, setFs] = useState<{ label: string; kind: string }[]>([]), [v, setV] = useState<Row | null>(null), o = (one.data?.object ?? {}) as Row, cols = list(o.fields);
  return (
    <Page title="Own objects" hint="Track anything beside clients and deals: cars, sites, contracts, machines. You choose the fields." action={<Btn strong onClick={() => { set({}); setFs([{ label: "", kind: "text" }]); }}>New object</Btn>}>
      <Said said={said} />
      {wrong && f ? <p role="alert" className="text-[13px] font-semibold text-foreground">{wrong}</p> : null}
      {f ? <Box title="New object" right={<Btn onClick={() => set(null)}>Close</Btn>}><div className="grid gap-3"><Text label="Name" value={str(f.name)} set={(x) => set({ ...f, name: x })} max={60} />{fs.map((x, i) => <div key={i} className="grid items-end gap-2 sm:grid-cols-[1fr_1fr_auto]"><Text label={`Field ${i + 1}`} value={x.label} set={(w) => setFs(fs.map((y, n) => (n === i ? { ...y, label: w } : y)))} max={60} /><Text label="Kind" value={x.kind} set={(w) => setFs(fs.map((y, n) => (n === i ? { ...y, kind: w } : y)))} options={KINDS} />{fs.length > 1 ? <Btn onClick={() => setFs(fs.filter((_, n) => n !== i))}>Remove</Btn> : null}</div>)}<div className="flex gap-2"><Btn onClick={() => setFs([...fs, { label: "", kind: "text" }])}>Add a field</Btn><Btn strong disabled={busy} onClick={() => { const bad = fieldTrouble(str(f.name), fs.map((x) => x.label)); if (bad) return setWrong(bad); setWrong(""); const ks = fieldKeys(fs.map((x) => x.label)); void act("crm.objects", { name: str(f.name), fields: fs.map((x, i) => ({ key: ks[i], label: x.label.trim(), kind: x.kind })) }, "The object is ready.").then((x) => x && set(null))}}>Save</Btn></div></div></Box> : null}
      <Box title="Your objects"><Read q={q} isEmpty={(d) => !list(d.objects).length} empty={<FirstState title="Your own objects will appear here" hint="Cars, sites, contracts or machines, with fields you choose." primaryCta={{ label: "New object", action: () => { set({}); setFs([{ label: "", kind: "text" }]); } }} />}>{(d) => <ul>{list(d.objects).map((x) => <Line key={str(x.id)} title={str(x.name)} note={`${list(x.fields).length} fields · ${str(x.rows)} lines`} right={<Btn onClick={() => { setId(id === x.id ? "" : str(x.id)); setV(null); }}>{id === x.id ? "Close" : "Open"}</Btn>} />)}</ul>}</Read></Box>
      {id && o.name ? <Box title={str(o.name)} right={<Btn strong onClick={() => setV({})}>Add a line</Btn>}>{v ? <div className="mb-4 grid gap-3"><Grid>{cols.map((c) => <Text key={str(c.key)} label={str(c.label)} type={c.kind === "date" ? "date" : "text"} value={str(((v.vals ?? {}) as Row)[str(c.key)])} set={(w) => setV({ ...v, vals: { ...((v.vals ?? {}) as Row), [str(c.key)]: w } })} options={c.kind === "yesno" ? [["", "Not set"], ["true", "Yes"], ["false", "No"]] : undefined} />)}</Grid><div className="flex gap-2"><Btn strong disabled={busy} onClick={() => { const z = (v.vals ?? {}) as Row, w: Row = {}; for (const c of cols) { const x = str(z[str(c.key)]); if (x !== "") w[str(c.key)] = c.kind === "yesno" ? x === "true" : c.kind === "number" ? (num(x) ?? x) : x; } void act("crm.objects", { object_id: id, ...(v.id ? { row_id: v.id, version: String(v.version) } : {}), vals: w }, "The line is saved.").then((x) => x && setV(null)); }}>Save</Btn><Btn onClick={() => setV(null)}>Close</Btn></div></div> : null}
        <Read q={one} isEmpty={(d) => !list(d.rows).length} empty="No line yet.">{(d) => <div className="overflow-x-auto"><table className="w-full text-left text-[13px] text-foreground"><thead><tr>{cols.map((c) => <th key={str(c.key)} className="py-2 pe-4 font-semibold text-muted-foreground">{str(c.label)}</th>)}<th /></tr></thead><tbody>{list(d.rows).map((x) => <tr key={str(x.id)} className="border-t border-border/70">{cols.map((c) => { const z = ((x.vals ?? {}) as Row)[str(c.key)]; return <td key={str(c.key)} className="py-2 pe-4">{c.kind === "yesno" ? (str(z) === "true" ? "Yes" : str(z) === "false" ? "No" : "") : str(z)}</td>; })}<td className="flex justify-end gap-2 py-2"><Btn onClick={() => setV(x)}>Change</Btn><Sure ask="Remove?" yes="Remove" onYes={() => void act("crm.objects", { object_id: id, delete_row: x.id }, "The line is removed.")}>Remove</Sure></td></tr>)}</tbody></table></div>}</Read></Box> : null}
    </Page>
  );
}

const ROLES = [["admin", "Admins"], ["manager", "Managers"], ["member", "Team members"], ["viewer", "Viewers"]] as const;
export function SeesWhat() {
  const { act, busy, said } = useAct(), { has } = usePack(), q = useDoor<Row>("crm.rights"), p = usePipelines(), fd = useFieldDefs(), g = useDoor<Row>("crm.groups.list", {}, has("crm.round_robin_email_assignment_to_team_members")), k = useDoor<Row>("crm.looks", {});
  const [f, set] = useState<Row>({ entity: "deal", field: "value", see: ["admin", "manager"] }), see = (f.see as string[]) ?? [], ps = p.data?.pipelines ?? [], teams = list(q.data?.teams), byP = (q.data?.fields_of_pipelines ?? {}) as Record<string, string[]>;
  const fields = [["value", "Value"], ...((fd.data?.fields ?? []) as unknown as Row[]).filter((x) => x.entity === f.entity).map((x) => [`custom.${str(x.key)}`, str(x.label)] as [string, string])] as [string, string][];
  const tick = (on: boolean, name: string, go: () => void) => <label key={name} className="ax-tap flex min-h-9 items-center gap-2 text-[13px] text-foreground"><input type="checkbox" className="size-4" checked={on} onChange={go} />{name}</label>;
  return (
    <Page title="Who sees what" hint="Hide a money field from a role, give a pipeline to its own team, and see who opened what. The owner always sees everything.">
      <Said said={said} />
      {has("crm.field_level_permissions_hide_sensitive_fields_by") ? <Box title="Fields by role"><div className="grid gap-3"><Grid><Text label="On" value={str(f.entity)} set={(v) => set({ ...f, entity: v, field: "value" })} options={[["deal", "Deals"], ["lead", "Leads"]]} /><Text label="Field" value={str(f.field)} set={(v) => set({ ...f, field: v })} options={fields} /></Grid><div className="flex flex-wrap gap-4">{ROLES.map(([r, w]) => tick(see.includes(r), `${w} see it`, () => set({ ...f, see: see.includes(r) ? see.filter((x) => x !== r) : [...see, r] })))}</div><div><Btn strong disabled={busy} onClick={() => void act("crm.rights", { entity: f.entity, field: f.field, see }, "Saved. It works from this moment.")}>Save</Btn></div>
        <Read q={q} isEmpty={(d) => !list(d.rules).length} empty="Everybody sees every field today.">{(d) => <ul>{list(d.rules).map((x, i) => <Line key={i} title={`${plain(x.entity)}: ${plain(str(x.field).replace("custom.", ""))}`} note={`Seen by ${((x.see as string[]) ?? []).join(", ")}`} />)}</ul>}</Read></div></Box> : null}
      {has("crm.multi_team_management_with_separate_pipelines_per") && ps.length ? <Box title="Pipelines by team"><ul>{ps.map((x) => { const on = teams.filter((t) => t.pipeline_id === x.id).map((t) => str(t.group_id)); return <Line key={x.id} title={x.name} note={on.length ? "Only these teams see it" : "Everybody sees it"}><div className="mt-1 flex flex-wrap gap-4">{list(g.data?.groups).map((t) => tick(on.includes(str(t.id)), str(t.name), () => void act("crm.rights", { pipeline_id: x.id, teams: on.includes(str(t.id)) ? on.filter((y) => y !== t.id) : [...on, str(t.id)] }, "Saved.")))}{!list(g.data?.groups).length ? <span className="ax-caption text-muted-foreground">Make a team first, under Teams and turns.</span> : null}</div></Line>; })}</ul></Box> : null}
      {has("crm.custom_pipeline_fields_per_pipeline") && ps.length && (fd.data?.fields ?? []).length ? <Box title="Own fields by pipeline"><ul>{((fd.data?.fields ?? []) as unknown as Row[]).filter((x) => x.entity === "deal").map((x) => { const on = byP[str(x.id)] ?? []; return <Line key={str(x.id)} title={str(x.label)} note={on.length ? "Only in these pipelines" : "In every pipeline"}><div className="mt-1 flex flex-wrap gap-4">{ps.map((y) => tick(on.includes(y.id), y.name, () => void act("crm.rights", { field_id: x.id, pipelines: on.includes(y.id) ? on.filter((z) => z !== y.id) : [...on, y.id] }, "Saved.")))}</div></Line>; })}</ul></Box> : null}
      <Box title="Who opened what"><Read q={k} isEmpty={(d) => !list(d.looks).length} empty="Nobody has opened a client, a quote or an invoice yet.">{(d) => <ul>{list(d.looks).slice(0, 50).map((x, i) => <Line key={i} title={str(x.who)} note={`${plain(x.kind)} · ${x.kind === "contact" ? str(x.ref) + " · " : ""}${when(x.at)}`} />)}</ul>}</Read></Box>
    </Page>
  );
}

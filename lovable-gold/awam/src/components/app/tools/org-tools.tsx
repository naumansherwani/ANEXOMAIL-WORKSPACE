/** What a company sets for itself: office networks, API keys, event calls, where its data lives, how long mail is kept, legal hold, companies, answered minutes (SQL E292). */
import { useState } from "react";

import { useAuth } from "@/lib/auth";
import { rpc } from "@/lib/rpc";
import { day, list, num, plain, str, useAct, useDoor, usePack, when, type Row } from "@/lib/tool-doors";
import { Box, Btn, Grid, Line, Page, Read, Said, Sure, Text } from "./kit";
import { FirstState } from "../FirstState";

export function Networks() {
  const { act, busy, said } = useAct(), q = useDoor<Row>("org.networks.list"), [f, set] = useState<Row>({}), now = list(q.data?.networks).map((x) => ({ net: str(x.net), name: str(x.name) }));
  const save = (n: Row[], w: string) => act("org.networks.save", { networks: n }, w);
  return (
    <Page title="Office networks" hint="With a list, your people can work only from these networks. Without a list, they can work from everywhere. You can never close your own network by mistake.">
      <Said said={said} />
      <Box title="Add a network"><div className="grid gap-3"><p className="text-[13px] text-muted-foreground">Your address now: <span className="select-all font-semibold text-foreground">{str(q.data?.your_address) || "Not available"}</span></p><Grid><Text label="Address or range" value={str(f.net)} set={(v) => set({ ...f, net: v })} max={60} hint="For example 203.0.113.0/24" /><Text label="Name" value={str(f.name)} set={(v) => set({ ...f, name: v })} max={80} /></Grid><div><Btn strong disabled={busy || !f.net} onClick={() => void save([...now, { net: str(f.net).trim(), name: str(f.name) || "Office" }], "The network is in the list. Only listed networks can work now.").then((x) => x && set({}))}>Add</Btn></div></div></Box>
      <Box title="Your networks"><Read q={q} isEmpty={(d) => !list(d.networks).length} empty="No list. Your people can work from everywhere.">{(d) => <ul>{list(d.networks).map((x) => <Line key={str(x.net)} title={str(x.name)} note={`${str(x.net)} · ${str(x.by)}`} right={<Sure ask="Take it off?" yes="Take off" onYes={() => void save(now.filter((y) => y.net !== x.net), "The network is off the list.")}>Take off</Sure>} />)}</ul>}</Read></Box>
    </Page>
  );
}

export function Keys() {
  const { act, busy, said } = useAct(), q = useDoor<Row>("org.api.keys"), [f, set] = useState<Row>({ days: "90" }), [k, setK] = useState("");
  return (
    <Page title="API keys" hint="Another program can read your clients, deals and activity with a key. A key sees what its maker sees, and ends by itself.">
      <Said said={said} />
      <Box title="New key"><div className="grid gap-3"><Grid><Text label="What it is for" value={str(f.name)} set={(v) => set({ ...f, name: v })} max={80} /><Text label="Ends after" value={str(f.days)} set={(v) => set({ ...f, days: v })} options={[["30", "30 days"], ["90", "90 days"], ["365", "1 year"]]} /></Grid><div><Btn strong disabled={busy || !f.name} onClick={() => void act("org.api.keyMake", { name: str(f.name), days: num(f.days) }, "The key is ready. Copy it now, it is shown only this one time.").then((x) => { if (x) { setK(str(x.key)); set({ days: "90" }); } })}>Make key</Btn></div>
        {k ? <div className="grid gap-2"><p className="select-all break-all rounded-[10px] border border-border p-3 font-mono text-[13px] text-foreground">{k}</p><div><Btn onClick={() => setK("")}>I have copied it</Btn></div></div> : null}<p className="ax-caption break-words text-muted-foreground">Read with: GET https://anexomail.com/rpc/org.api.read?what=deals and the header Authorization: Bearer followed by the key. what can be contacts, deals, leads or activity.</p></div></Box>
      <Box title="Your keys"><Read q={q} isEmpty={(d) => !list(d.keys).length} empty="No key yet.">{(d) => <ul>{list(d.keys).map((x) => { const over = !!x.stopped_at || new Date(str(x.ends_at)) < new Date(); return <Line key={str(x.id)} title={`${str(x.name)} (…${str(x.ends_with)})`} note={`${str(x.by)} · ${x.stopped_at ? `stopped ${day(x.stopped_at)}` : `ends ${day(x.ends_at)}`} · read ${str(x.reads) || "0"} times${x.last_at ? `, last ${when(x.last_at)}` : ""}`} right={!over ? <Sure ask="Stop this key?" yes="Stop it" onYes={() => void act("org.api.keyStop", { id: x.id }, "The key does not work any more.")}>Stop</Sure> : null} />; })}</ul>}</Read></Box>
    </Page>
  );
}

const EV = [["deal.stage", "A deal changes stage"], ["quote", "Quotes"], ["invoice", "Invoices"], ["ticket", "Support cases"], ["note", "Notes"], ["consent", "Client agreements"], ["rule", "Rules"], ["audit", "Company record, for your security system"]] as const;
export function Events() {
  const { act, busy, said } = useAct(), { has } = usePack(), q = useDoor<Row>("org.events.list"), [f, set] = useState<Row | null>(null), [s, setS] = useState(""), ks = (f?.kinds as string[]) ?? [];
  return (
    <Page title="Event calls" hint="When something happens here, your own system is called at once. Every call is signed, and tried again when your system does not answer." action={<Btn strong onClick={() => set({ kinds: ["deal.stage"] })}>New address</Btn>}>
      <Said said={said} />
      {f ? <Box title={f.id ? "Change" : "New address"} right={<Btn onClick={() => set(null)}>Close</Btn>}><div className="grid gap-3"><Text label="Address of your system" value={str(f.url)} set={(v) => set({ ...f, url: v })} max={500} hint="It must start with https://" /><div className="flex flex-wrap gap-4">{EV.filter((x) => x[0] !== "audit" || has("enterprise.full_audit_log_export_to_your_siem")).map(([v, w]) => <label key={v} className="ax-tap flex min-h-9 items-center gap-2 text-[13px] text-foreground"><input type="checkbox" className="size-4" checked={ks.includes(v)} onChange={() => set({ ...f, kinds: ks.includes(v) ? ks.filter((x) => x !== v) : [...ks, v] })} />{w}</label>)}</div><div><Btn strong disabled={busy} onClick={() => void act("org.events.save", { ...(f.id ? { id: f.id } : {}), url: str(f.url).trim(), kinds: ks }, "Saved. The next event goes there.").then((x) => { if (x) { set(null); setS(str(x.secret)); } })}>Save</Btn></div></div></Box> : null}
      {s ? <Box title="Your signing secret"><p className="mb-2 text-[13px] text-muted-foreground">Your system checks every call with it. It is shown only this one time.</p><p className="select-all break-all rounded-[10px] border border-border p-3 font-mono text-[13px] text-foreground">{s}</p><div className="mt-2"><Btn onClick={() => setS("")}>I have copied it</Btn></div></Box> : null}
      <Box title="Your addresses"><Read q={q} isEmpty={(d) => !list(d.targets).length} empty={<FirstState title="Your addresses will appear here" hint="Your own system is told the moment something happens." primaryCta={{ label: "New address", action: () => set({ kinds: ["deal.stage"] }) }} />}>{(d) => <ul>{list(d.targets).map((x) => <Line key={str(x.id)} title={str(x.url)} note={[((x.kinds as string[]) ?? []).map((k) => EV.find((e) => e[0] === k)?.[1] ?? k).join(", "), num(x.waiting) ? `${str(x.waiting)} waiting` : "", x.is_on === false ? "off after too many failures" : "", x.last_error ? `last fault: ${str(x.last_error)}` : ""].filter(Boolean).join(" · ")} right={<><Btn onClick={() => set(x)}>Change</Btn><Sure ask="Remove it?" yes="Remove" onYes={() => void act("org.events.save", { delete: x.id }, "The address is removed.")}>Remove</Sure></>} />)}</ul>}</Read></Box>
    </Page>
  );
}

export function Place() {
  const q = useDoor<Row>("org.data.place"), u = useDoor<Row>("org.uptime", { days: 30 });
  return (
    <Page title="Where your data lives" hint="The real place of every part, and the minutes our service answered, counted by the service itself.">
      <Box title="Places"><Read q={q} isEmpty={(d) => !list(d.places).length} empty="Not available.">{(d) => <ul>{list(d.places).map((x) => <Line key={str(x.what)} title={str(x.what)} right={<span className="text-[13px] font-semibold text-foreground">{[str(x.place), str(x.country)].filter(Boolean).join(", ")}</span>} />)}</ul>}</Read></Box>
      <Box title="Answered minutes, last 30 days"><Read q={u} isEmpty={(d) => !list(d.parts).some((x) => num(x.minutes))} empty="Counting has just started. The first full hour appears here soon.">{(d) => <ul>{list(d.parts).map((x) => <Line key={str(x.part)} title={plain(x.part)} note={`${str(x.answered)} of ${str(x.minutes)} minutes, since ${day(x.since)}`} right={<b className="tabular-nums text-foreground">{x.percent == null ? "Not yet" : `${str(x.percent)}%`}</b>} />)}</ul>}</Read></Box>
    </Page>
  );
}

export function Keeping() {
  const { act, busy, said } = useAct(), { has } = usePack(), K = has("enterprise.custom_data_retention_policies_per_folder_and"), H = has("enterprise.legal_hold_lock_records_from_deletion_during");
  const q = useDoor<Row>("org.keep", {}, K), h = useDoor<Row>("org.hold", {}, H), [f, set] = useState<Row>({ mailbox: "*", folder: "inbox", days: "365" }), [y, setY] = useState<Row>({ who: "one" }), [e, setE] = useState<Row | null>(null);
  return (
    <Page title="Keeping and legal hold" hint="How long mail stays in each folder, and which records nobody may delete while a dispute runs. A hold is always stronger than a keeping time.">
      <Said said={said} />
      {K ? <Box title="Keeping time"><div className="grid gap-3"><Grid><Text label="Mailbox" value={str(f.mailbox)} set={(v) => set({ ...f, mailbox: v })} max={254} hint="An address of your company, or * for all" /><Text label="Folder" value={str(f.folder)} set={(v) => set({ ...f, folder: v })} options={[["inbox", "Inbox"], ["archive", "Archive"], ["sent", "Sent"], ["*", "All three"]]} /><Text label="Days, 30 to 3650" value={str(f.days)} set={(v) => set({ ...f, days: v })} max={4} /></Grid><div><Sure ask="Older mail moves to Trash by itself. Save it?" yes="Save" onYes={() => void act("org.keep", { mailbox: str(f.mailbox) || "*", folder: f.folder, days: str(f.days) }, "The keeping time is saved.")}>Save</Sure></div>
        <Read q={q} isEmpty={(d) => !list(d.rules).length} empty="No keeping time. All mail stays.">{(d) => <><p className="ax-caption mb-2 text-muted-foreground">{num(d.would_move_now) ? `${str(d.would_move_now)} conversations are older than your rules and move to Trash in the next round.` : "Nothing is older than your rules now."}</p><ul>{list(d.rules).map((x, i) => <Line key={i} title={`${x.mailbox === "*" ? "Every mailbox" : str(x.mailbox)}, ${x.folder === "*" ? "all folders" : str(x.folder)}`} note={`${str(x.by)} · ${day(x.at)}`} right={<><b className="text-foreground">{str(x.days)} days</b><Sure ask="Remove it?" yes="Remove" onYes={() => void act("org.keep", { mailbox: x.mailbox, folder: x.folder, remove: true }, "The keeping time is removed.")}>Remove</Sure></>} />)}</ul></>}</Read></div></Box> : null}
      {H ? <Box title="Legal hold"><div className="grid gap-3"><Grid><Text label="Hold" value={str(y.who)} set={(v) => setY({ ...y, who: v })} options={[["one", "Everything of one client"], ["all", "The whole company"]]} />{y.who === "one" ? <Text label="Client's email" type="email" value={str(y.email)} set={(v) => setY({ ...y, email: v })} max={254} /> : null}<Text label="Why" value={str(y.reason)} set={(v) => setY({ ...y, reason: v })} max={500} /></Grid><div><Btn strong disabled={busy} onClick={() => void act("org.hold", { reason: str(y.reason), ...(y.who === "all" ? { whole_company: "true" } : { email: str(y.email) }) }, "The hold is on. Nobody can delete these records.").then((x) => x && setY({ who: "one" }))}>Start hold</Btn></div>
        {e ? <div className="grid gap-3 border-t border-border/70 pt-3"><Text label={`Why does the hold on ${str(e.email) || "the whole company"} end?`} value={str(e.why)} set={(v) => setE({ ...e, why: v })} max={500} /><div className="flex gap-2"><Btn strong disabled={busy} onClick={() => void act("org.hold", { end: e.id, reason: str(e.why) }, "The hold has ended.").then((x) => x && setE(null))}>End hold</Btn><Btn onClick={() => setE(null)}>Close</Btn></div></div> : null}
        <Read q={h} isEmpty={(d) => !list(d.holds).length} empty="No hold.">{(d) => <ul>{list(d.holds).map((x) => <Line key={str(x.id)} title={str(x.email) || "The whole company"} note={`${str(x.reason)} · ${str(x.by_who)} · ${day(x.at)}${x.ended_at ? ` · ended ${day(x.ended_at)}` : ""}`} right={!x.ended_at ? <Btn onClick={() => setE({ ...x, why: "" })}>End</Btn> : null} />)}</ul>}</Read></div></Box> : null}
    </Page>
  );
}

export function Companies() {
  const { act, busy, said } = useAct(), q = useDoor<Row>("org.companies"), [f, set] = useState<Row | null>(null), auth = useAuth();
  const open = async (id: string) => { await rpc("workspace.setActive", { org_id: id }); location.assign("/app"); void auth; };
  return (
    <Page title="Your companies" hint="Every company you belong to under one sign-in. Each keeps its own mail, people and record; nothing is mixed.">
      <Said said={said} />
      {f ? <Box title={`Group of ${str(f.name)}`} right={<Btn onClick={() => set(null)}>Close</Btn>}><div className="grid gap-3"><Text label="Group name" value={str(f.g)} set={(v) => set({ ...f, g: v })} max={80} hint="For example: Europe, or Hotels" /><div className="flex gap-2"><Btn strong disabled={busy} onClick={() => void act("org.companies", { org_id2: f.id, name: str(f.g) }, "The company is in the group.").then((x) => x && set(null))}>Save</Btn>{f.group ? <Btn onClick={() => void act("org.companies", { org_id2: f.id, remove: true }, "The company is out of the group.").then((x) => x && set(null))}>Take out</Btn> : null}</div></div></Box> : null}
      <Box title="Companies"><Read q={q} isEmpty={(d) => !list(d.companies).length} empty="Not available.">{(d) => <ul>{list(d.companies).map((x) => <Line key={str(x.id)} title={str(x.name)} note={[str(x.group), ((x.domains as string[]) ?? []).join(", ") || "no verified domain", `${str(x.people)} people`, x.open_deals != null ? `${str(x.open_deals)} open deals` : "", plain(x.role)].filter(Boolean).join(" · ")} right={<>{x.role === "owner" ? <Btn onClick={() => set({ ...x, g: str(x.group) })}>Group</Btn> : null}{x.id === d.active ? <b className="text-[13px] text-foreground">Open now</b> : <Btn strong onClick={() => void open(str(x.id))}>Open</Btn>}</>} />)}</ul>}</Read></Box>
    </Page>
  );
}

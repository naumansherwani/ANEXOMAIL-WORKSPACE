/** Quotes and signing, invoices and money, the texts a team shares, the client's own page (SQL E291). Every total is worked out by the database. */
import { useState } from "react";

import { cash, day, dayForServer, list, onceId, plain, str, useAct, useDoor, usePack, when, type Row } from "@/lib/tool-doors";
import { Box, Btn, Grid, Line, Page, Read, Said, Sure, Text } from "./kit";
import { FirstState } from "../FirstState";

export const CURRENCIES = ["GBP", "USD", "EUR", "PKR", "AED", "SAR", "CAD", "AUD", "CHF", "JPY", "INR", "SGD"].map((c) => [c, c] as const);
type L = { what: string; qty: string; price: string };
const none: L = { what: "", qty: "1", price: "" };
function Lines({ lines, set }: { lines: L[]; set: (l: L[]) => void }) {
  const put = (i: number, k: keyof L, v: string) => set(lines.map((x, n) => (n === i ? { ...x, [k]: v } : x)));
  return (
    <div className="grid gap-2">
      {lines.map((l, i) => (
        <div key={i} className="grid items-end gap-2 sm:grid-cols-[1fr_90px_130px_auto]">
          <Text label={`Line ${i + 1}`} value={l.what} set={(v) => put(i, "what", v)} max={200} />
          <Text label="Quantity" value={l.qty} set={(v) => put(i, "qty", v)} max={12} />
          <Text label="Price each" value={l.price} set={(v) => put(i, "price", v)} max={16} />
          {lines.length > 1 ? <Btn onClick={() => set(lines.filter((_, n) => n !== i))}>Remove</Btn> : null}
        </div>
      ))}
      <div><Btn onClick={() => set([...lines, { ...none }])}>Add a line</Btn></div>
    </div>
  );
}
const toLines = (v: unknown): L[] => { const a = list(v).map((x) => ({ what: str(x.what), qty: str(x.qty), price: str(x.price) })); return a.length ? a : [{ ...none }]; };

export function Quotes() {
  const { act, busy, said } = useAct(), { has } = usePack();
  const q = useDoor<Row>("crm.quotes.list"), r = useDoor<Row>("crm.renewals", { days: 90 }), t = useDoor<Row>("crm.templates.list", { kind: "quote" }, has("crm.quote_templates_library"));
  const [f, set] = useState<Row | null>(null), [lines, setLines] = useState<L[]>([{ ...none }]);
  const put = (k: string) => (v: string) => set({ ...f, [k]: v });
  const open = (x: Row) => { set({ currency: "GBP", tax_percent: "0", ...x }); setLines(toLines(x.lines)); };
  const save = async () => { const x = await act("crm.quotes.save", { ...(f?.id ? { id: f.id, version: f.version } : {}), title: str(f?.title), email: str(f?.email), intro: str(f?.intro), currency: str(f?.currency), tax_percent: str(f?.tax_percent) || "0", valid_until: str(f?.valid_until) || null, renews_on: str(f?.renews_on) || null, deal_id: f?.deal_id ?? null, lines }, "The quote is saved. It has not been sent yet."); if (x) set(null); };
  return (
    <Page title="Quotes and signing" hint="Write a quote, send it, and see when the client opens and signs it. The client signs on a page of your company, with no account." action={<Btn strong onClick={() => open({})}>New quote</Btn>}>
      <Said said={said} />
      {f ? (
        <Box title={f.id ? `Quote ${str(f.no)}` : "New quote"} right={<Btn onClick={() => set(null)}>Close</Btn>}>
          <div className="grid gap-3">
            {list(t.data?.templates).length && !f.id ? <Text label="Start from a template" value="" set={(v) => { const x = list(t.data?.templates).find((y) => y.id === v); if (x) set({ ...f, title: str(x.subject) || str(x.name), intro: str(x.body) }); }} options={[["", "Choose"], ...list(t.data?.templates).map((x) => [str(x.id), str(x.name)] as const)]} /> : null}
            <Grid><Text label="Title" value={str(f.title)} set={put("title")} max={200} /><Text label="Client's email" type="email" value={str(f.email)} set={put("email")} max={254} /><Text label="Currency" value={str(f.currency)} set={put("currency")} options={CURRENCIES} />
              <Text label="Tax, percent" value={str(f.tax_percent)} set={put("tax_percent")} max={7} /><Text label="Valid until" type="date" value={str(f.valid_until)} set={put("valid_until")} /><Text label="Renews on" type="date" value={str(f.renews_on)} set={put("renews_on")} hint="You are reminded before this day." /></Grid>
            <Text label="Words before the lines" area value={str(f.intro)} set={put("intro")} max={40000} />
            <Lines lines={lines} set={setLines} />
            <div><Btn strong disabled={busy} onClick={() => void save()}>Save quote</Btn></div>
          </div>
        </Box>
      ) : null}
      <Box title="Your quotes">
        <Read q={q} isEmpty={(d) => !list(d.quotes).length} empty={<FirstState title="Your first quote will appear here" hint="Add a line and a price, then send it to your client." primaryCta={{ label: "New quote", action: () => open({}) }} />}>
          {(d) => <ul>{list(d.quotes).map((x) => (
            <Line key={str(x.id)} title={`${str(x.no)}. ${str(x.title)}`} note={[str(x.email), plain(x.state), x.signed_at ? `signed ${when(x.signed_at)}` : x.viewed_at ? `opened ${when(x.viewed_at)}` : x.sent_at ? `sent ${when(x.sent_at)}` : "", x.valid_until ? `valid until ${day(x.valid_until)}` : ""].filter(Boolean).join(" · ")}
              right={<><b className="tabular-nums text-foreground">{cash(x.total, x.currency)}</b>{x.state !== "signed" ? <Btn onClick={() => open(x)}>Change</Btn> : null}{x.state === "draft" ? <Btn strong disabled={busy} onClick={() => void act("crm.quotes.send", { id: x.id, version: x.version }, "The quote is on its way to the client.")}>Send</Btn> : null}</>} />))}</ul>}
        </Read>
      </Box>
      <Box title="Renewals in the next 90 days">
        <Read q={r} isEmpty={(d) => !list(d.renewals).length} empty="Nothing renews in the next 90 days. A signed quote with a renewal day appears here.">
          {(d) => <ul>{list(d.renewals).map((x) => <Line key={str(x.id)} title={str(x.title)} note={`${str(x.email)} · ${day(x.renews_on)}`} right={<b className="text-foreground">{cash(x.total, x.currency)}</b>} />)}</ul>}
        </Read>
      </Box>
    </Page>
  );
}

export function Invoices() {
  const { act, busy, said } = useAct(), { has } = usePack();
  const q = useDoor<Row>("crm.invoices.list"), signed = useDoor<Row>("crm.quotes.list");
  const [f, set] = useState<Row | null>(null), [lines, setLines] = useState<L[]>([{ ...none }]), [pay, setPay] = useState<Row | null>(null);
  const put = (k: string) => (v: string) => set({ ...f, [k]: v });
  const save = async () => { const base = { ...(f?.id ? { id: f.id } : {}), due_on: str(f?.due_on), repeats: str(f?.repeats) || "no", pay_words: str(f?.pay_words) }; const x = await act("crm.invoices.save", f?.quote_id ? { ...base, quote_id: f.quote_id } : { ...base, title: str(f?.title), email: str(f?.email), currency: str(f?.currency), tax_percent: str(f?.tax_percent) || "0", lines }, "The invoice is saved. It has not been sent yet."); if (x) set(null); };
  return (
    <Page title="Invoices" hint="The client pays straight into your own bank account. Anexomail never holds your money; you write down what arrived." action={<Btn strong onClick={() => { set({ currency: "GBP", tax_percent: "0", repeats: "no" }); setLines([{ ...none }]); }}>New invoice</Btn>}>
      <Said said={said} />
      {f ? (
        <Box title={f.id ? `Invoice ${str(f.no)}` : "New invoice"} right={<Btn onClick={() => set(null)}>Close</Btn>}>
          <div className="grid gap-3">
            {!f.id ? <Text label="From a signed quote" value={str(f.quote_id)} set={put("quote_id")} options={[["", "No, write it here"], ...list(signed.data?.quotes).filter((x) => x.state === "signed").map((x) => [str(x.id), `${str(x.no)}. ${str(x.title)}`] as const)]} /> : null}
            <Grid>
              {!f.quote_id ? <><Text label="Title" value={str(f.title)} set={put("title")} max={200} /><Text label="Client's email" type="email" value={str(f.email)} set={put("email")} max={254} /><Text label="Currency" value={str(f.currency)} set={put("currency")} options={CURRENCIES} /><Text label="Tax, percent" value={str(f.tax_percent)} set={put("tax_percent")} max={7} /></> : null}
              <Text label="Due on" type="date" value={str(f.due_on)} set={put("due_on")} />
              {has("crm.recurring_invoices_for_retainers_and_subscriptions") ? <Text label="Repeats" value={str(f.repeats)} set={put("repeats")} options={[["no", "No"], ["month", "Every month"], ["year", "Every year"]]} /> : null}
            </Grid>
            {!f.quote_id ? <Lines lines={lines} set={setLines} /> : null}
            <Text label="How the client pays you" area value={str(f.pay_words)} set={put("pay_words")} max={2000} hint="Your bank name, account and reference. This is printed on the invoice." />
            <div><Btn strong disabled={busy} onClick={() => void save()}>Save invoice</Btn></div>
          </div>
        </Box>
      ) : null}
      {pay ? (
        <Box title={`Money received for invoice ${str(pay.no)}`} right={<Btn onClick={() => setPay(null)}>Close</Btn>}>
          <div className="grid gap-3"><Grid><Text label="Amount" value={str(pay.amount)} set={(v) => setPay({ ...pay, amount: v })} hint={`Still open: ${cash(pay.left, pay.currency)}`} max={16} /><Text label="Arrived on" type="date" value={str(pay.paid_on)} set={(v) => setPay({ ...pay, paid_on: v })} /><Text label="Reference" value={str(pay.reference)} set={(v) => setPay({ ...pay, reference: v })} max={200} /></Grid>
            <div><Btn strong disabled={busy} onClick={() => void act("crm.invoices.paid", { id: pay.id, client_id: pay.once, amount: str(pay.amount), paid_on: dayForServer(str(pay.paid_on)), reference: str(pay.reference) }, "The payment is written down.").then((x) => x && setPay(null))}>Write it down</Btn></div></div>
        </Box>
      ) : null}
      <Box title="Your invoices">
        <Read q={q} isEmpty={(d) => !list(d.invoices).length} empty={<FirstState title="Your first invoice will appear here" hint="Make one from a signed quote, or start a new one." primaryCta={{ label: "New invoice", action: () => { set({ currency: "GBP", tax_percent: "0", repeats: "no" }); setLines([{ ...none }]); } }} />}>
          {(d) => <ul>{list(d.invoices).map((x) => (
            <Line key={str(x.id)} title={`${str(x.no)}. ${str(x.title)}`} note={[str(x.email), plain(x.state), x.due_on ? `due ${day(x.due_on)}` : "", x.repeats && x.repeats !== "no" ? `every ${str(x.repeats)}` : ""].filter(Boolean).join(" · ")}
              right={<><b className="tabular-nums text-foreground">{cash(x.total, x.currency)}</b>
                {x.state === "draft" ? <><Btn onClick={() => { set(x); setLines(toLines(x.lines)); }}>Change</Btn><Btn strong disabled={busy} onClick={() => void act("crm.invoices.send", { id: x.id }, "The invoice is on its way to the client.")}>Send</Btn></> : null}
                {x.state === "sent" || x.state === "overdue" ? <><Btn strong onClick={() => setPay({ ...x, amount: str(x.left), once: onceId() })}>Money received</Btn><Sure ask="Cancel this invoice?" yes="Cancel it" onYes={() => void act("crm.invoices.void", { id: x.id, stop_repeat: true }, "The invoice is cancelled.")}>Cancel</Sure></> : null}</>} />))}</ul>}
        </Read>
      </Box>
    </Page>
  );
}

export function Texts() {
  const { act, busy, said } = useAct(), { has } = usePack(), q = useDoor<Row>("crm.templates.list");
  const [f, set] = useState<Row | null>(null), put = (k: string) => (v: string) => set({ ...f, [k]: v });
  const kinds = [["mail", "Email"], ...(has("crm.quote_templates_library") ? [["quote", "Quote"], ["contract", "Contract"]] : [])] as [string, string][];
  return (
    <Page title="Templates" hint="One text for the whole team. {{name}} and {{company}} are filled in when it is sent." action={<Btn strong onClick={() => set({ kind: "mail" })}>New template</Btn>}>
      <Said said={said} />
      {f ? <Box title={f.id ? str(f.name) : "New template"} right={<Btn onClick={() => set(null)}>Close</Btn>}><div className="grid gap-3"><Grid><Text label="For" value={str(f.kind)} set={put("kind")} options={kinds} /><Text label="Name" value={str(f.name)} set={put("name")} max={80} /><Text label="Subject" value={str(f.subject)} set={put("subject")} max={200} /></Grid><Text label="Text" area value={str(f.body)} set={put("body")} max={40000} />
        <div className="flex gap-2"><Btn strong disabled={busy} onClick={() => void act("crm.templates.save", { id: f.id ?? null, kind: f.kind, name: str(f.name), subject: str(f.subject), body: str(f.body) }, "The template is saved.").then((x) => x && set(null))}>Save</Btn>{f.id ? <Sure ask="Remove this template?" yes="Remove it" onYes={() => void act("crm.templates.save", { id: f.id, kind: f.kind, delete: true }, "The template is removed.").then(() => set(null))}>Remove</Sure> : null}</div></div></Box> : null}
      <Box title="Shared with your team"><Read q={q} isEmpty={(d) => !list(d.templates).length} empty={<FirstState title="Your templates will appear here" hint="Write one and everybody in your team can use it." primaryCta={{ label: "New template", action: () => set({ kind: "mail" }) }} />}>
        {(d) => <ul>{list(d.templates).map((x) => <Line key={str(x.id)} title={str(x.name)} note={`${plain(x.kind)} · ${str(x.owner)} · ${when(x.updated_at)}`} right={<Btn onClick={() => set(x)}>Open</Btn>} />)}</ul>}</Read></Box>
    </Page>
  );
}

export function ClientPage() {
  const { act, busy, said } = useAct(), { has } = usePack();
  const b = useDoor<Row>("org.brand.get", {}, has("crm.portal_branding_with_your_company_logo_and")), brand = (b.data?.brand ?? {}) as Row;
  const [mail, setMail] = useState(""), [title, setTitle] = useState(""), [body, setBody] = useState(""), [f, set] = useState<Row | null>(null);
  const pick = (file?: File) => { if (!file) return; const r = new FileReader(); r.onload = () => set({ ...f, logo: String(r.result) }); r.readAsDataURL(file); };
  return (
    <Page title="Client page" hint="Every client gets one page of your company: quotes to sign, invoices, papers and support requests. The long link is the key, and you can end it at any time.">
      <Said said={said} />
      <Box title="Give a client the page"><div className="grid gap-3"><Grid><Text label="Client's email" type="email" value={mail} set={setMail} max={254} /><Text label="Paper to add, title" value={title} set={setTitle} max={200} hint="Leave empty to add no paper." /></Grid>{title ? <Text label="Paper, text" area value={body} set={setBody} max={40000} /> : null}
        <div className="flex flex-wrap gap-2"><Btn strong disabled={busy || !mail} onClick={() => void act("crm.portal.link", { email: mail, ...(title ? { document: { title, body } } : {}) }, "The client gets an email with the link now. The link works for 90 days.").then((x) => { if (x) { setTitle(""); setBody(""); } })}>Email the link</Btn><Sure ask="End every link of this client?" yes="End them" onYes={() => void act("crm.portal.link", { email: mail, stop: true }, "The links of this client have ended.")}>End the links</Sure></div></div></Box>
      {has("crm.portal_branding_with_your_company_logo_and") ? <Box title="Your logo and colour" right={!f ? <Btn onClick={() => set({ name: str(brand.name), colour: str(brand.colour) || "#1b2f66" })}>Change</Btn> : <Btn onClick={() => set(null)}>Close</Btn>}>
        <Read q={b} isEmpty={() => false} empty="">{() => f ? <div className="grid gap-3"><Grid><Text label="Name on the page" value={str(f.name)} set={(v) => set({ ...f, name: v })} max={80} /><Text label="Colour" type="color" value={str(f.colour)} set={(v) => set({ ...f, colour: v })} /><label className="grid gap-1 text-[13px] font-semibold text-foreground">Logo<input type="file" accept="image/png,image/webp,image/jpeg" onChange={(e) => pick(e.target.files?.[0])} className="ax-tap min-w-0 max-w-full text-[13px] font-normal file:me-3 file:min-h-11 file:cursor-pointer file:rounded-[10px] file:border file:border-solid file:border-border file:bg-transparent file:px-4 file:text-[13px] file:font-semibold file:text-foreground" /></label></Grid><div><Btn strong disabled={busy} onClick={() => void act("org.brand.set", { name: f.name, colour: f.colour, ...(f.logo ? { logo: f.logo } : {}) }, "Your page wears your logo and colour now.").then((x) => x && set(null))}>Save</Btn></div></div>
          : <div className="flex items-center gap-3 text-[14px] text-foreground">{str(brand.logo).startsWith("data:image/") ? <img src={str(brand.logo)} alt="" className="max-h-12 max-w-40" /> : null}<span>{str(brand.name) || "No name set yet"}</span>{brand.colour ? <span className="size-6 rounded-full border border-border" style={{ background: str(brand.colour) }} aria-hidden /> : null}</div>}</Read></Box> : null}
    </Page>
  );
}

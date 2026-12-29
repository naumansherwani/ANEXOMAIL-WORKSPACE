import { createFileRoute } from "@tanstack/react-router";
import { useQuery } from "@tanstack/react-query";
import { useState } from "react";

import { Box, Btn, Line, Said, Text } from "@/components/app/tools/kit";
import type { ApiError } from "@/lib/api";
import { rpc } from "@/lib/rpc";
import { cash, day, list, plain, str, when, type Row } from "@/lib/tool-doors";

/**
 * /c/<secret> — the page of a client of one of our customers: quotes to sign, invoices, papers, requests (SQL E291). Public on purpose: the client
 * has no account, the long secret in the link is the only key. It wears the company's own logo and colour and never shows an inside note, an owner or another client.
 */
export const Route = createFileRoute("/c/$token")({
  ssr: false,
  head: () => ({ meta: [{ title: "Your page" }, { name: "robots", content: "noindex, nofollow" }, { name: "referrer", content: "no-referrer" }] }),
  component: ClientPage,
});

function ClientPage() {
  const { token } = Route.useParams();
  const q = useQuery<Row, ApiError>({ queryKey: ["client-page", token], queryFn: () => rpc<Row>("crm.portal.open", { token }), retry: false });
  const b = useQuery<Row, ApiError>({ queryKey: ["client-brand", token], queryFn: () => rpc<Row>("crm.portal.brand", { token }), retry: false });
  const [name, setName] = useState(""), [said, setSaid] = useState<{ ok: boolean; words: string } | null>(null), [busy, setBusy] = useState(false), [ask, setAsk] = useState<Row>({ subject: "", body: "" }), [ans, setAns] = useState<Record<string, string>>({});
  const go = async (door: string, input: Row, words: string) => { setBusy(true); try { await rpc(door, { token, ...input }); setSaid({ ok: true, words }); await q.refetch(); return true; } catch (e) { setSaid({ ok: false, words: e instanceof Error ? e.message : "This could not be done right now." }); return false; } finally { setBusy(false); } };
  const d = q.data ?? {}, brand = (b.data?.brand ?? {}) as Row, logo = str(brand.logo), colour = /^#[0-9a-f]{6}$/.test(str(brand.colour)) ? str(brand.colour) : undefined;
  const lines = (x: Row) => <ul className="mt-2 text-[13px] text-foreground">{list(x.lines).map((l, i) => <li key={i} className="flex justify-between gap-3 py-1"><span className="min-w-0 break-words">{str(l.what)} × {str(l.qty)}</span><span className="tabular-nums">{cash(l.price, x.currency)}</span></li>)}</ul>;
  return (
    <main className="min-h-[100dvh] bg-background px-4 py-8 pb-[max(2rem,env(safe-area-inset-bottom))] sm:px-6 sm:py-12">
      <div className="mx-auto grid w-full max-w-2xl gap-5">
        <header className="border-b-2 border-border pb-4" style={colour ? { borderColor: colour } : undefined}>{/^data:image\/(png|webp|jpeg);base64,/.test(logo) ? <img src={logo} alt="" className="mb-3 max-h-14 max-w-48" /> : null}<h1 className="text-xl font-bold text-foreground">{str(brand.name) || str(d.company) || "Your page"}</h1>{d.email ? <p className="mt-1 text-[13px] text-muted-foreground">For {str(d.email)}. This link works until {day(d.ends_at)}.</p> : null}</header>
        <Said said={said} />
        {q.isPending ? <p role="status" className="text-sm text-muted-foreground">Opening your page…</p> : q.isError ? <p className="text-[14px] text-foreground">{q.error.message || "This link has ended."} Please ask the company for a new link.</p> : <>
          {list(d.quotes).map((x) => <Box key={str(x.id)} title={`Quote ${str(x.no)}: ${str(x.title)}`} right={<b className="text-foreground">{cash(x.total, x.currency)}</b>}>
            {x.intro ? <p className="whitespace-pre-wrap text-[14px] text-foreground">{str(x.intro)}</p> : null}{lines(x)}
            <p className="ax-caption mt-2 text-muted-foreground">{[plain(x.state), x.valid_until ? `valid until ${day(x.valid_until)}` : "", x.signed_at ? `signed by ${str(x.signed_name ?? x.signer)} on ${when(x.signed_at)}` : ""].filter(Boolean).join(" · ")}</p>
            {x.state === "sent" || x.state === "viewed" ? <div className="mt-3 grid gap-3"><Text label="Your full name" value={name} set={setName} max={120} /><div className="flex flex-wrap gap-2"><Btn strong disabled={busy || name.trim().length < 2} onClick={() => void go("crm.quote.sign", { id: x.id, yes: true, name, text256: x.text256 }, "Thank you. The quote is signed.")}>I agree and sign</Btn><Btn disabled={busy} onClick={() => void go("crm.quote.sign", { id: x.id, yes: false, name, text256: x.text256 }, "The company knows that you said no.")}>No, thank you</Btn></div></div> : null}
          </Box>)}
          {list(d.invoices).map((x) => <Box key={str(x.id)} title={`Invoice ${str(x.no)}: ${str(x.title)}`} right={<b className="text-foreground">{cash(x.total, x.currency)}</b>}>{lines(x)}<p className="ax-caption mt-2 text-muted-foreground">{[plain(x.state), x.due_on ? `due ${day(x.due_on)}` : "", x.state !== "paid" ? `open: ${cash(x.left, x.currency)}` : ""].filter(Boolean).join(" · ")}</p>{x.pay_words && x.state !== "paid" ? <p className="mt-2 select-text whitespace-pre-wrap text-[13px] text-foreground">{str(x.pay_words)}</p> : null}</Box>)}
          {list(d.documents).map((x, i) => <Box key={i} title={str(x.title)}><p className="whitespace-pre-wrap text-[14px] text-foreground">{str(x.body)}</p></Box>)}
          {list(d.requests).map((x) => <Box key={str(x.id)} title={`Request ${str(x.no)}: ${str(x.subject)}`} right={<span className="ax-caption text-muted-foreground">{plain(x.state)}</span>}><ul>{list(x.lines).map((l, i) => <Line key={i} title={<span className="whitespace-pre-wrap font-normal">{str(l.body)}</span>} note={`${l.side === "customer" ? "You" : "The company"} · ${when(l.at)}`} />)}</ul><div className="mt-3 grid gap-2"><Text label="Your answer" area value={ans[str(x.id)] ?? ""} set={(v) => setAns({ ...ans, [str(x.id)]: v })} max={8000} /><div><Btn strong disabled={busy || !ans[str(x.id)]?.trim()} onClick={() => void go("crm.portal.ticket", { id: x.id, body: ans[str(x.id)] }, "Your answer is sent.").then((y) => y && setAns({}))}>Send</Btn></div></div></Box>)}
          <Box title="Ask a question"><div className="grid gap-3"><Text label="Subject" value={str(ask.subject)} set={(v) => setAsk({ ...ask, subject: v })} max={200} /><Text label="Your question" area value={str(ask.body)} set={(v) => setAsk({ ...ask, body: v })} max={8000} /><div><Btn strong disabled={busy || !str(ask.subject).trim() || !str(ask.body).trim()} onClick={() => void go("crm.portal.ticket", ask, "Your question is sent. The answer comes here and by email.").then((y) => y && setAsk({ subject: "", body: "" }))}>Send question</Btn></div></div></Box>
        </>}
      </div>
    </main>
  );
}

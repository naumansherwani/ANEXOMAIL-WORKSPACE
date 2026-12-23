import { useMutation, useQuery, useQueryClient } from "@tanstack/react-query";
import { useState, type FormEvent } from "react";

import { Button } from "@/components/ui/button";
import {
  NOT_FOUND_WORDS, OFF_CONFIRM, checkAddress, fetchKeyDir, publishWords, rowState, setHidden, setPublish, type KeyDirRow,
} from "@/lib/max-key-directory";

/**
 * Business Max ONLY (mounted by MaxMailKey.tsx): Settings > Mail security > Key directory, the approved shape of the demo
 * AWAM-MAX-KEY-DIRECTORY-DEMO-23DEC.html. The server decides who may change what; this screen only shows it.
 */
const errText = (e: unknown) => (e instanceof Error && e.message ? e.message : "This could not be changed. Please try again.");
const when = (ts: number | undefined) => (ts ? new Date(ts * 1000).toLocaleString() : "Not yet");

function Chip({ tone, children }: { tone: "ok" | "warn" | "plain"; children: string }) {
  const c = tone === "ok" ? "border-emerald-500/40 text-emerald-300" : tone === "warn" ? "border-amber-400/45 text-amber-200" : "border-border text-foreground";
  return <span className={`inline-flex items-center gap-1.5 rounded-full border px-2.5 py-0.5 text-[12px] font-semibold ${c}`}>{tone !== "plain" ? <span className="size-2 rounded-full bg-current" /> : null}{children}</span>;
}

export function MaxKeyDirectory() {
  const qc = useQueryClient();
  const q = useQuery({ queryKey: ["mailkey", "directory"], queryFn: fetchKeyDir, retry: false, staleTime: 15_000 });
  const [confirmOff, setConfirmOff] = useState(false);
  const [note, setNote] = useState<string | null>(null);
  const [addr, setAddr] = useState("");
  const [answer, setAnswer] = useState<boolean | null>(null);
  const refresh = () => void qc.invalidateQueries({ queryKey: ["mailkey", "directory"] });

  const pub = useMutation({ mutationFn: setPublish, onSuccess: () => { setNote(null); setAnswer(null); setConfirmOff(false); refresh(); }, onError: (e) => setNote(errText(e)) });
  const hide = useMutation({ mutationFn: (r: KeyDirRow) => setHidden(r.id, !r.hidden), onSuccess: () => { setNote(null); setAnswer(null); refresh(); }, onError: (e) => setNote(errText(e)) });
  const look = useMutation({ mutationFn: checkAddress, onSuccess: (v) => setAnswer(Boolean(v.found)), onError: () => setAnswer(false) });
  const onCheck = (e: FormEvent) => {
    e.preventDefault();
    if (addr.trim()) look.mutate(addr.trim());
  };

  if (q.isLoading) return <section className="rounded-2xl border border-border bg-card p-5 text-[14px] text-muted-foreground">Loading the key directory…</section>;
  if (q.isError || !q.data) return <section className="rounded-2xl border border-border bg-card p-5 text-[14px] text-muted-foreground">Data unavailable</section>;
  const s = q.data;
  const domain = s.domains[0] ?? null;

  return (
    <div className="grid gap-4" data-testid="max-key-directory">
      <section className="min-w-0 rounded-2xl border border-border bg-card p-5">
        <h2 className="text-[17px] font-semibold text-foreground">Key directory</h2>
        <p className="mt-1.5 max-w-[66ch] text-[13.5px] leading-[1.6] text-muted-foreground">
          Other mail systems can find the lock key of your company mailboxes here, so they can send you mail that only that mailbox can open. Every change is written in your company's signed record.
        </p>
      </section>

      <section className="min-w-0 rounded-2xl border border-border bg-card p-5">
        <div className="flex flex-wrap items-center justify-between gap-4">
          <div className="min-w-0 flex-[1_1_260px]">
            <h3 className="text-[15px] font-semibold text-foreground">Let other mail systems find our keys</h3>
            <p className="mt-1 text-[13.5px] text-muted-foreground">{publishWords(s.publish)}</p>
            {!s.manager ? <p className="mt-1 text-[12px] text-muted-foreground">Only the owner or an admin of your company can change this.</p> : null}
          </div>
          <button
            type="button"
            role="switch"
            aria-checked={s.publish}
            aria-label="Let other mail systems find our keys"
            disabled={!s.manager || pub.isPending}
            onClick={() => (s.publish ? setConfirmOff(true) : pub.mutate(true))}
            className={`relative h-[30px] w-[52px] shrink-0 rounded-full border transition disabled:cursor-not-allowed disabled:opacity-45 ${s.publish ? "border-primary bg-primary" : "border-border bg-muted"}`}
          >
            <span className={`absolute top-[3px] left-[3px] size-[22px] rounded-full bg-white transition-transform ${s.publish ? "translate-x-[22px]" : ""}`} />
          </button>
        </div>
        {confirmOff ? (
          <div className="mt-4 rounded-xl border border-amber-400/45 bg-amber-400/10 p-4">
            <p className="text-[14px] text-amber-100"><b>Turn the directory off?</b> {OFF_CONFIRM}</p>
            <div className="mt-3 flex flex-wrap gap-2">
              <Button variant="outline" className="min-h-11" disabled={pub.isPending} onClick={() => pub.mutate(false)}>Turn off</Button>
              <Button variant="ghost" className="min-h-11" onClick={() => setConfirmOff(false)}>Keep it on</Button>
            </div>
          </div>
        ) : null}
        <div className="mt-4 grid grid-cols-[repeat(auto-fit,minmax(180px,1fr))] gap-3">
          <div className="rounded-xl border border-border p-3.5"><small className="block text-[12px] text-muted-foreground">Mailboxes listed</small><b className="text-[18px]">{s.listed}</b></div>
          <div className="rounded-xl border border-border p-3.5"><small className="block text-[12px] text-muted-foreground">Looked up this month</small><b className="text-[18px]">{s.served_month}</b></div>
          <div className="rounded-xl border border-border p-3.5"><small className="block text-[12px] text-muted-foreground">Record last signed</small><b className="text-[15px]">{when(s.head?.ts)}</b></div>
        </div>
      </section>

      <section className="min-w-0 rounded-2xl border border-border bg-card p-5">
        <h3 className="text-[15px] font-semibold text-foreground">Mailboxes</h3>
        <p className="mt-1 text-[13.5px] text-muted-foreground">Hide a mailbox and its key is no longer listed. The mailbox keeps working and keeps its key.</p>
        {s.rows.length === 0 ? (
          <p className="mt-4 text-[14px] text-muted-foreground">Your company has no mailbox yet.</p>
        ) : (
          <div className="mt-3 overflow-x-auto">
            <table className="w-full border-collapse text-[14px]">
              <thead>
                <tr className="text-left text-[12px] uppercase tracking-wide text-muted-foreground">
                  <th className="py-2 pr-2 font-semibold">Mailbox</th><th className="py-2 pr-2 font-semibold">Key</th><th className="py-2 pr-2 font-semibold">In the directory</th><th className="py-2" />
                </tr>
              </thead>
              <tbody>
                {s.rows.map((r) => {
                  const st = rowState(r, s.publish);
                  return (
                    <tr key={r.id} className="border-t border-border">
                      <td className="py-3 pr-2 font-semibold break-all">{r.address}{r.mine ? <span className="ml-1 text-[12px] font-normal text-muted-foreground">(you)</span> : null}</td>
                      <td className="py-3 pr-2">{r.key ? "Ready" : "Not made yet"}</td>
                      <td className="py-3 pr-2"><Chip tone={st.tone}>{st.label}</Chip></td>
                      <td className="py-3 text-right">
                        <Button variant="outline" className="min-h-11" disabled={!r.can_change || hide.isPending} onClick={() => hide.mutate(r)}>
                          {r.hidden ? "Show" : "Hide"}
                        </Button>
                      </td>
                    </tr>
                  );
                })}
              </tbody>
            </table>
          </div>
        )}
        <p className="mt-2 text-[12px] text-muted-foreground">
          {s.manager ? "Each person can hide or show their own mailbox. The owner and admins can change every mailbox." : "You can hide or show your own mailbox. The other mailboxes are changed by the owner or an admin."}
        </p>
        {note ? <p role="alert" className="mt-3 text-[13.5px] text-destructive">{note}</p> : null}
      </section>

      <section className="min-w-0 rounded-2xl border border-border bg-card p-5">
        <h3 className="text-[15px] font-semibold text-foreground">Check an address</h3>
        <p className="mt-1 text-[13.5px] text-muted-foreground">See what another mail system sees for one of your addresses.</p>
        <form className="mt-3 flex flex-wrap gap-2" onSubmit={onCheck}>
          <label htmlFor="kd-check" className="basis-full text-[12px] text-muted-foreground">Address</label>
          <input id="kd-check" type="text" inputMode="email" autoComplete="off" value={addr} onChange={(e) => { setAddr(e.target.value); setAnswer(null); }} placeholder="name@yourcompany.com" className="min-h-11 min-w-0 flex-[1_1_240px] rounded-xl border border-border bg-background px-3.5 text-[14px]" />
          <Button type="submit" className="min-h-11" disabled={look.isPending || !addr.trim()}>Check</Button>
        </form>
        {answer !== null ? (
          <div className="mt-3 rounded-xl border border-border p-3.5 text-[13.5px]" role="status">
            {answer ? <><Chip tone="ok">Found</Chip> <span className="text-muted-foreground">Other mail systems get this mailbox's key and can lock mail for it.</span></> : <><Chip tone="plain">Not found</Chip> <span className="text-muted-foreground">{NOT_FOUND_WORDS}</span></>}
          </div>
        ) : null}
      </section>

      <section className="min-w-0 rounded-2xl border border-border bg-card p-5">
        <h3 className="text-[15px] font-semibold text-foreground">Your company domain</h3>
        {domain ? (
          <p className="mt-1 text-[13.5px] text-muted-foreground">For addresses on <b className="text-foreground">{domain}</b>, other mail systems first ask at <b className="text-foreground">openpgpkey.{domain}</b>, then at your own domain. Today the answer comes from your own domain.</p>
        ) : (
          <p className="mt-1 text-[13.5px] text-muted-foreground">Verify your company domain on the Domains page first. Then other mail systems can find keys for addresses on it.</p>
        )}
      </section>
    </div>
  );
}

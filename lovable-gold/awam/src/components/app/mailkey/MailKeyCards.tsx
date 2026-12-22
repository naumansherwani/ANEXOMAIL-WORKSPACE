import { useMutation, useQuery, useQueryClient } from "@tanstack/react-query";
import { Check, Minus, X } from "lucide-react";
import { useRef, useState, type ReactNode } from "react";

import { Button } from "@/components/ui/button";
import { keptKey, makeDeviceKey } from "@/lib/mail-device-key";
import {
  PROOF_STEPS, answerAlert, checkMailKey, fetchKeyList, fpGroups, keyFileBase64, keyReceiptFile, proofWords, publishKey, revokeKey, writeKeptFp,
  type KeyMailbox, type ProofResult, type StepState,
} from "@/lib/mail-key-watch";

/**
 * Settings > Mail security > Post-quantum mail key: the cards of the approved demo v2 (his word 22 Dec 2026 19:40). This file holds only the cards; WHICH package
 * sees them, with which policy and words, is decided in two separate files (one per package), never here. Colours come from the package's own skin tokens.
 * Every number and line on these cards is read from the server or worked out on this device; nothing is sample data.
 */
export type MailKeyPolicy = {
  testId: string;
  eyebrow: string;
  lead: string;
  advised: "standard" | "highest";
  advisedLine: string;
  answerLifeS: number;
  answerLifeWords: string;
  historyWords: string;
};

const STRENGTH = {
  standard: { name: "Standard", sign: "ML-DSA-65 + Ed25519", enc: "ML-KEM-768 + X25519", use: "Everyday company mail. Fast on every device." },
  highest: { name: "Highest", sign: "ML-DSA-87 + Ed448", enc: "ML-KEM-1024 + X448", use: "Boards, legal and government work. Larger key, strongest setting." },
} as const;
const levelOf = (primary: string | undefined): keyof typeof STRENGTH => (primary?.includes("87") ? "highest" : "standard");
const when = (v: string | number | null | undefined) => {
  if (v === null || v === undefined || v === "") return "";
  const d = new Date(typeof v === "number" ? v * 1000 : v);
  return Number.isNaN(d.getTime()) ? "" : d.toLocaleString();
};
const errText = (e: unknown) => (e instanceof Error && e.message ? e.message : "This could not be done. Please try again.");

function Card({ title, sub, children, full }: { title: string; sub?: string; children: ReactNode; full?: boolean }) {
  return (
    <section className={`min-w-0 rounded-2xl border border-border bg-card p-5 ${full ? "lg:col-span-2" : ""}`}>
      <h2 className="text-[15px] font-semibold text-foreground">{title}</h2>
      {sub ? <p className="mt-1.5 text-[13px] leading-[1.6] text-muted-foreground">{sub}</p> : null}
      <div className="mt-4">{children}</div>
    </section>
  );
}
function Pill({ tone, children }: { tone: "ok" | "bad" | "warn"; children: ReactNode }) {
  const c = tone === "ok" ? "border-emerald-500/40 text-emerald-400" : tone === "bad" ? "border-destructive/50 text-destructive" : "border-amber-400/40 text-amber-300";
  return <span className={`inline-flex items-center rounded-full border px-2.5 py-0.5 text-[12px] ${c}`}>{children}</span>;
}
function Msg({ tone, children }: { tone: "ok" | "bad"; children: ReactNode }) {
  return (
    <div role={tone === "bad" ? "alert" : "status"} className={`mt-5 rounded-xl border px-4 py-3.5 text-[14.5px] leading-[1.6] ${tone === "ok" ? "border-emerald-500/30 bg-emerald-500/10" : "border-destructive/40 bg-destructive/10"}`}>
      {children}
    </div>
  );
}
function Rows({ rows }: { rows: [string, ReactNode][] }) {
  return (
    <dl className="grid grid-cols-[max-content_minmax(0,1fr)] gap-x-4 gap-y-1.5 text-[13.5px]">
      {rows.map(([k, v]) => (
        <div key={k} className="contents">
          <dt className="text-muted-foreground">{k}</dt>
          <dd className="min-w-0 break-words">{v}</dd>
        </div>
      ))}
    </dl>
  );
}
function StepIcon({ s }: { s: StepState | "idle" }) {
  const base = "grid size-[22px] shrink-0 place-items-center rounded-full border text-[12px]";
  if (s === "ok") return <span className={`${base} border-transparent bg-emerald-500/20 text-emerald-400`}><Check className="size-3.5" aria-label="Passed" /></span>;
  if (s === "fail") return <span className={`${base} border-transparent bg-destructive/20 text-destructive`}><X className="size-3.5" aria-label="Failed" /></span>;
  return <span className={`${base} border-border text-muted-foreground`}><Minus className="size-3.5" aria-label="Not checked" /></span>;
}

export function MailKeyScreen({ policy }: { policy: MailKeyPolicy }) {
  const qc = useQueryClient();
  const list = useQuery({ queryKey: ["mailkey", "list"], queryFn: fetchKeyList, retry: false, staleTime: 15_000 });
  const boxes = list.data?.mailboxes ?? [];
  const [picked, setPicked] = useState<string | null>(null);
  const box: KeyMailbox | null = boxes.find((b) => b.address_id === picked) ?? boxes[0] ?? null;
  // KEY WATCH: at every sign-in (MailKeyWatcher) and every time this page opens, the device asks what the world is given for this mailbox and compares
  const look = useQuery({
    queryKey: ["mailkey", "watch", box?.address_id ?? ""],
    queryFn: () => checkMailKey(box!.address_id, box!.address),
    enabled: Boolean(box),
    retry: false,
    staleTime: 0,
  });
  const watch = look.data?.watch ?? null;
  const proof: ProofResult | null = look.data?.proof ?? null;
  const state = look.data?.state ?? null;
  const [proofShown, setProofShown] = useState(false);
  const [note, setNote] = useState<{ tone: "ok" | "bad"; text: string } | null>(null);
  const [revoking, setRevoking] = useState(false);
  const [reason, setReason] = useState("");
  const [level, setLevel] = useState<keyof typeof STRENGTH>(policy.advised);
  const file = useRef<HTMLInputElement>(null);
  const refresh = () => {
    void qc.invalidateQueries({ queryKey: ["mailkey"] });
  };

  const publish = useMutation({
    mutationFn: async (f: File) => {
      const read = keyFileBase64(new Uint8Array(await f.arrayBuffer()));
      if (!read.key) throw new Error(read.reason ?? "This file is not a public key file.");
      return publishKey(box!.address_id, read.key);
    },
    onSuccess: (r) => {
      // the owner's own device now remembers the key it published
      if (box?.mine && look.data?.addr256) writeKeptFp(look.data.addr256, r.fp);
      setNote({ tone: "ok", text: r.unchanged ? "This key is already published for this mailbox." : "Your key is published. Senders can find it now." });
      refresh();
    },
    onError: (e) => setNote({ tone: "bad", text: errText(e) }),
  });
  // AW-PQC N2: the key is MADE ON THIS DEVICE; only the public key goes to the server, the secret part stays here (wrapped, never exported)
  const here = useQuery({ queryKey: ["mailkey", "here", box?.address ?? ""], queryFn: () => keptKey(box!.address), enabled: Boolean(box?.mine), retry: false, staleTime: 0 });
  const holdsKey = Boolean(here.data && box?.key && here.data.primaryFpr === box.key.fp);
  const makeHere = useMutation({
    mutationFn: async () => {
      const made = await makeDeviceKey(box!.address);
      if (!made.ok) throw new Error(made.reason);
      return publishKey(box!.address_id, made.publicB64);
    },
    onSuccess: (r) => {
      if (box?.mine && look.data?.addr256) writeKeptFp(look.data.addr256, r.fp);
      setNote({ tone: "ok", text: "Your mail key was made on this device and published. Locked mail for you opens here." });
      refresh();
    },
    onError: (e) => setNote({ tone: "bad", text: errText(e) }),
  });
  const revoke = useMutation({
    mutationFn: async () => {
      const r = await revokeKey(box!.key!.id, reason.trim());
      if (box?.mine) await Promise.all((watch?.alerts ?? []).map((a) => answerAlert(a.id, "not_me").catch(() => null)));
      return r;
    },
    onSuccess: () => {
      if (box?.mine && look.data?.addr256) writeKeptFp(look.data.addr256, "none");
      setRevoking(false);
      setReason("");
      setNote({ tone: "ok", text: "The key is revoked. Senders stop finding it at once." });
      refresh();
    },
    onError: (e) => setNote({ tone: "bad", text: errText(e) }),
  });
  const itWasMe = useMutation({
    mutationFn: async () => {
      await Promise.all((watch?.alerts ?? []).map((a) => answerAlert(a.id, "it_was_me")));
    },
    onSuccess: () => {
      if (box?.mine && look.data?.addr256 && watch) writeKeptFp(look.data.addr256, watch.world_fp);
      refresh();
    },
    onError: (e) => setNote({ tone: "bad", text: errText(e) }),
  });
  const saveReceipt = () => {
    if (!watch?.line || !proof?.ok) return;
    const url = URL.createObjectURL(new Blob([keyReceiptFile(watch.address, watch.line)], { type: "application/json" }));
    const a = document.createElement("a");
    a.href = url;
    a.download = "mail-key-receipt.json";
    a.click();
    URL.revokeObjectURL(url);
  };

  const reasonOk = reason.trim().length >= 3 && reason.trim().length <= 200;
  const lv = STRENGTH[box?.key ? levelOf(box.key.primary) : level];
  const history = watch?.history ?? [];

  return (
    <div className="min-h-0 flex-1 overflow-y-auto px-ax-5 py-ax-5" data-testid={policy.testId}>
      <p className="ax-eyebrow">{policy.eyebrow}</p>
      {/* his 22 Dec 22:39 word (words sat on top of each other): the global h1 rule is weight 800, tracking -0.042em, line-height 1.0; here the heading gets its own size, normal tracking and room */}
      <h1 className="mt-3 text-[22px] font-semibold leading-[1.3] tracking-normal text-foreground">Post-quantum mail key</h1>
      <p className="mt-3 max-w-[68ch] text-[15px] leading-[1.65] text-muted-foreground">{policy.lead}</p>

      {list.isError ? <Msg tone="bad">Data unavailable. Please try again in a moment.</Msg> : null}
      {list.isSuccess && boxes.length === 0 ? (
        <Msg tone="ok">You have no company mailbox yet. Create your mailbox on the Domains page first; then its key is managed here.</Msg>
      ) : null}

      {box ? (
        <div className="mt-6 grid grid-cols-1 gap-5 lg:grid-cols-2">
          <Card title="Your mailbox key" sub="Only the owner of this mailbox or a company admin can change it.">
            <label className="sr-only" htmlFor="mk-box">Mailbox</label>
            <select id="mk-box" className="min-h-11 w-full rounded-lg border border-border bg-background px-3 text-[14px]" value={box.address_id}
              onChange={(e) => { setPicked(e.target.value); setNote(null); setProofShown(false); setRevoking(false); }}>
              {boxes.map((b) => <option key={b.address_id} value={b.address_id}>{b.address}</option>)}
            </select>
            <input ref={file} type="file" accept=".asc,.pgp,.gpg,.key,application/pgp-keys" className="sr-only" aria-label="Public key file"
              onChange={(e) => { const f = e.target.files?.[0]; e.target.value = ""; if (f) { setNote(null); publish.mutate(f); } }} />
            <div className="mt-3">
              {box.key ? (
                <>
                  <Pill tone="ok">Active · senders can find it</Pill>
                  <p className="mt-2 break-all rounded-lg bg-background px-3 py-2 font-mono text-[13px] leading-relaxed" aria-label="Fingerprint">{fpGroups(box.key.fp)}</p>
                  {box.mine ? <p className="mt-2 text-[12.5px] text-muted-foreground" data-testid="mk-here">{holdsKey ? "This device holds your key: locked mail for you opens here." : "This device does not hold this key. Locked mail for you opens on the device that made it."}</p> : null}
                  <Rows rows={[["Signing", lv.sign], ["Encryption", lv.enc], ["Published", when(box.key.published)],
                    ["Record", `Line ${box.key.ledger_seq} on the company's signed system ledger (SHA-256 and SHA-512). Your address is not written in it.`]]} />
                  <div className="mt-3 flex flex-wrap gap-2">
                    <Button type="button" variant="outline" className="min-h-11" disabled={publish.isPending} onClick={() => file.current?.click()}>Replace key</Button>
                    {box.mine ? <Button type="button" variant="outline" className="min-h-11" disabled={makeHere.isPending} onClick={() => makeHere.mutate()}>{makeHere.isPending ? "Making your key..." : "Make a new key on this device"}</Button> : null}
                    <Button type="button" variant="destructive" className="min-h-11" onClick={() => setRevoking(true)}>Revoke key</Button>
                  </div>
                </>
              ) : (
                <>
                  <Pill tone="warn">No key yet</Pill>
                  <div className="mt-3 rounded-xl border border-dashed border-border px-4 py-5 text-center">
                    <p className="text-[15px] font-semibold">Add your public key</p>
                    <p className="mt-1 text-[12.5px] text-muted-foreground">An OpenPGP version 6 key file (.asc or .pgp). Upload only the public key. Your private key never leaves your device.</p>
                    <div className="mt-3 flex flex-wrap justify-center gap-2">
                      <Button type="button" className="min-h-11" disabled={publish.isPending} onClick={() => file.current?.click()}>{publish.isPending ? "The server is reading your key..." : "Choose file"}</Button>
                      {box.mine ? <Button type="button" variant="outline" className="min-h-11" disabled={makeHere.isPending} onClick={() => makeHere.mutate()} data-testid="mk-make-here">{makeHere.isPending ? "Making your key..." : "Make a key on this device"}</Button> : null}
                    </div>
                  </div>
                </>
              )}
              {revoking && box.key ? (
                <div className="mt-3 rounded-xl border border-border bg-background p-3">
                  <p className="text-[14px] font-semibold">Revoke this key?</p>
                  <p className="text-[13px] text-muted-foreground">Senders stop finding it at once. The key stays in your history and is never deleted.</p>
                  <label htmlFor="mk-why" className="mt-2 block text-[13px]">Reason (3 to 200 characters)</label>
                  <textarea id="mk-why" maxLength={200} value={reason} onChange={(e) => setReason(e.target.value)} className="mt-1 min-h-[70px] w-full rounded-lg border border-border bg-card p-2.5 text-[14px]" />
                  <div className="mt-2 flex flex-wrap gap-2">
                    <Button type="button" variant="destructive" className="min-h-11" disabled={!reasonOk || revoke.isPending} onClick={() => revoke.mutate()}>Revoke</Button>
                    <Button type="button" variant="outline" className="min-h-11" onClick={() => { setRevoking(false); setReason(""); }}>Keep it</Button>
                  </div>
                </div>
              ) : null}
              {note ? <Msg tone={note.tone}>{note.text}</Msg> : null}
            </div>
          </Card>

          <Card title="How a sender finds your key" sub="The answer travels signed (Ed25519 and ML-DSA-65) and the browser checks it before showing anything.">
            <ol className="grid grid-cols-2 gap-2 text-[12.5px] sm:grid-cols-4">
              {[["1 · Ask", `A sender asks for ${box.address}.`], ["2 · Check", "Key active, mailbox active, owner unchanged."], ["3 · Plan", "The company's plan is active."], ["4 · Answer", "The key, or \"not found\". Nothing else."]].map(([t, d]) => (
                <li key={t} className="rounded-lg bg-background p-2.5"><b className="block text-[13px]">{t}</b>{d}</li>
              ))}
            </ol>
            <p className="mt-3 text-[13px] text-muted-foreground">A stranger, a closed mailbox and a company whose plan ended all get the same "not found". No one learns which mailboxes exist.</p>
            <h3 className="mt-4 text-[14px] font-semibold">If your plan ends</h3>
            <p className="text-[13px] text-muted-foreground">The key is kept safe and shown to no one. It comes back the day the plan comes back.</p>
          </Card>

          <Card title="Strength of the key" sub="The database accepts two strengths and checks the exact size of each. The person chooses when the key is made.">
            <div className="flex flex-wrap gap-1.5" role="group" aria-label="Strength">
              {(Object.keys(STRENGTH) as (keyof typeof STRENGTH)[]).map((k) => (
                <button key={k} type="button" aria-pressed={level === k} onClick={() => setLevel(k)}
                  className={`min-h-11 rounded-lg border px-3.5 text-[13px] ${level === k ? "border-primary text-foreground" : "border-border text-muted-foreground"}`}>
                  {STRENGTH[k].name}{policy.advised === k ? " · advised" : ""}
                </button>
              ))}
            </div>
            <div className="mt-3"><Rows rows={[["Signing", STRENGTH[level].sign], ["Encryption", STRENGTH[level].enc], ["For", STRENGTH[level].use]]} /></div>
            <p className="mt-2 text-[12.5px] text-muted-foreground">{policy.advisedLine}</p>
            <h3 className="mt-4 text-[14px] font-semibold">Key history</h3>
            <p className="text-[13px] text-muted-foreground">A key is only ever replaced or revoked. It is never deleted. {policy.historyWords}</p>
            {history.length === 0 ? <p className="mt-2 text-[13px] text-muted-foreground">No key has been published for this mailbox yet.</p> : (
              <ol className="mt-2 border-l-2 border-border pl-3 text-[13.5px]">
                {history.map((h) => (
                  <li key={h.seq} className="pb-2">
                    {h.kind === "key.active" ? "Published" : h.kind === "key.replaced" ? "Replaced" : "Revoked"}
                    <small className="block break-all text-muted-foreground">{fpGroups(h.fp).slice(0, 19)}… · {when(h.at)} · record line {h.seq}{h.reason ? ` · reason: ${h.reason}` : ""}</small>
                  </li>
                ))}
              </ol>
            )}
          </Card>

          <Card title="Proof on this device" sub="One button. Your own device checks that the record of your key is real and was never changed. No trust in our server is needed.">
            <Button type="button" className="min-h-11" disabled={look.isFetching || !watch?.line} onClick={() => { setProofShown(true); void look.refetch(); }}>
              {look.isFetching && proofShown ? "Checking..." : "Check my key record"}
            </Button>
            {!watch?.line && look.isSuccess ? <p className="mt-2 text-[13px] text-muted-foreground">There is no record to check until a key is published for this mailbox.</p> : null}
            {proofShown && !look.isFetching ? (
              <>
                <ol className="mt-3 grid gap-1.5">
                  {PROOF_STEPS.map(([t, d], i) => (
                    <li key={t} className="grid grid-cols-[26px_minmax(0,1fr)] items-start gap-2.5 rounded-lg bg-background px-2.5 py-2 text-[13.5px]">
                      <StepIcon s={proof ? proof.steps[i]! : "idle"} />
                      <div>{t}<span className="block text-[12px] text-muted-foreground">{proof && proof.steps[i] === "skip" ? "Not checked" : d}</span></div>
                    </li>
                  ))}
                </ol>
                <Msg tone={proof?.ok ? "ok" : "bad"}>{proof ? proofWords(proof) : "This could not be checked. No tick is shown. Please try again."}</Msg>
                {proof?.ok ? <Button type="button" variant="outline" className="mt-2 min-h-11" onClick={saveReceipt}>Save the receipt</Button> : null}
              </>
            ) : null}
          </Card>

          <Card title="Key watch" sub="This device remembers your key. At every sign-in, and every time you open this page, it asks the directory what the world sees for your mailbox, and compares.">
            {look.isLoading ? <p className="text-[13px] text-muted-foreground">Asking the directory...</p> : null}
            {look.isSuccess && !watch ? <Msg tone="bad">Data unavailable. The watch could not ask the directory just now.</Msg> : null}
            {watch && !watch.mine ? <p className="text-[13px] text-muted-foreground">The watch runs on the mailbox owner's own device. As an admin you see the key, not the owner's alert.</p> : null}
            {watch?.mine && state === "no_key" ? <p className="text-[13px] text-muted-foreground">No key is published, and this device holds none. Nothing to compare yet.</p> : null}
            {watch?.mine && state === "first_look" ? <Msg tone="ok">This device now remembers the key the world sees. From the next look on, any change is shown here.</Msg> : null}
            {watch?.mine && state === "matches" ? <Msg tone="ok">The world sees the same key this device holds. Last checked {when(watch.as_of)}.</Msg> : null}
            {watch?.mine && state === "changed" ? (
              <Msg tone="bad">
                {watch.world_fp === "none"
                  ? "This device holds a key, but the directory now shows none. If you did not revoke it, write to resolved@anexomail.com."
                  : "The directory shows a key this device does not know. Senders may be locking mail with a key that is not yours. Revoke it now, then add your own key again."}
                <div className="mt-2.5 flex flex-wrap gap-2">
                  {watch.world_fp !== "none" && box.key ? (
                    <Button type="button" variant="destructive" className="min-h-11" onClick={() => { setReason("This key was not added by me"); setRevoking(true); }}>Revoke that key</Button>
                  ) : null}
                  <Button type="button" variant="outline" className="min-h-11" disabled={itWasMe.isPending} onClick={() => itWasMe.mutate()}>It was me, on another device</Button>
                </div>
              </Msg>
            ) : null}
          </Card>

          <Card title="Fresh answers for senders" sub="A sender never keeps your key. Every answer carries its own time and a short life.">
            <Rows rows={[
              ["Answer made", watch ? `${when(watch.as_of)}, signed with Ed25519 and ML-DSA-65` : ""],
              ["Good for", policy.answerLifeWords],
              ["After you revoke", "The very next ask says \"not found\". An answer given earlier stops being used when its short life ends, never later."],
            ]} />
          </Card>
        </div>
      ) : null}
    </div>
  );
}

/**
 * Move-In M3 on the customer page (AWAM only): the few questions of step 2 and the reply to the written plan of step 3.
 * Every rule is the database's (SQL E252) through the engine doors movein.answers.set and movein.plan.reply; this panel only
 * shows what the server says may be done now, and never says saved unless the server said so.
 * One build for phone, tablet and computer: the grid flexes, every control is at least 44 px high.
 */
import { useId, useState } from "react";

import { useMoveInAnswers, useMoveInPlanReply } from "@/lib/movein";
import { answersFormError, answersSummary, changeNoteError, initialAnswers, m3ErrorText, providerLabel, type AnswersForm, type MoveInM3 } from "@/lib/movein-m3";

const FIELD = "ax-focus mt-1 min-h-11 w-full rounded-md border border-input bg-transparent px-3 text-sm text-foreground";
const BTN = "ax-press ax-tap min-h-11 rounded-lg px-4 text-sm font-semibold disabled:opacity-60";

export function MoveInM3Panel({ dealId, m3 }: { dealId: string; m3: MoveInM3 }) {
  return (
    <>
      {(m3.can_answer || m3.answers) && <AnswersCard dealId={dealId} m3={m3} />}
      {(m3.can_reply || m3.last_reply) && <PlanCard dealId={dealId} m3={m3} />}
    </>
  );
}

function AnswersCard({ dealId, m3 }: { dealId: string; m3: MoveInM3 }) {
  const save = useMoveInAnswers();
  const [editing, setEditing] = useState(!m3.answers);
  const [f, setF] = useState<AnswersForm>(() => initialAnswers(m3));
  const [slip, setSlip] = useState<string | null>(null);
  const [done, setDone] = useState<string | null>(null);
  const ids = { p: useId(), n: useId(), a: useId(), b: useId(), t: useId() };
  const set = (k: keyof AnswersForm) => (e: { target: { value: string } }) => setF((x) => ({ ...x, [k]: e.target.value }));

  const submit = (e: { preventDefault: () => void }) => {
    e.preventDefault();
    setDone(null);
    const bad = answersFormError(f, m3);
    setSlip(bad);
    if (bad) return;
    save.mutate(
      { id: dealId, provider: f.provider, mailboxes: Number(f.mailboxes), from: f.from, to: f.to, note: f.note.trim() },
      {
        onSuccess: (r) => {
          setDone(r.unchanged ? "These are the details we already have." : "Saved. Our engineers are writing your move plan.");
          setEditing(false);
        },
      },
    );
  };

  return (
    <section aria-label="Your details" className="space-y-3 rounded-xl border p-4">
      <div className="flex flex-wrap items-baseline justify-between gap-2">
        <h3 className="text-base font-semibold tracking-tight">Your details</h3>
        {m3.answers && m3.can_answer && !editing && (
          <button type="button" onClick={() => { setEditing(true); setDone(null); }} className={`${BTN} border border-border text-foreground`}>
            Change my details
          </button>
        )}
      </div>

      {m3.answers && !editing && <p className="text-sm">{answersSummary(m3.answers)}</p>}
      {m3.answers?.note && !editing && <p className="text-sm text-muted-foreground">Your note: {m3.answers.note}</p>}
      {done && <p role="status" className="text-sm text-success">{done}</p>}

      {editing && m3.can_answer && (
        <form onSubmit={submit} noValidate className="space-y-3">
          <p className="text-sm text-muted-foreground">
            Three short questions, so we can write your move plan. Your current mailboxes keep working the whole time.
          </p>
          <div className="grid gap-3 sm:grid-cols-2">
            <label htmlFor={ids.p} className="text-sm">
              Your current email provider
              <select id={ids.p} value={f.provider} onChange={set("provider")} className={FIELD} required>
                <option value="">Choose one</option>
                {m3.providers.map((p) => (
                  <option key={p} value={p}>{providerLabel(p)}</option>
                ))}
              </select>
            </label>
            <label htmlFor={ids.n} className="text-sm">
              Mailboxes to move{m3.mailboxes_max != null ? ` (up to ${m3.mailboxes_max})` : ""}
              <input id={ids.n} type="number" inputMode="numeric" min={1} max={m3.mailboxes_max ?? undefined} step={1} value={f.mailboxes} onChange={set("mailboxes")} className={FIELD} required />
            </label>
            <label htmlFor={ids.a} className="text-sm">
              Earliest day for the switch
              <input id={ids.a} type="date" min={m3.window_first_day} max={m3.window_last_day} value={f.from} onChange={set("from")} className={FIELD} required />
            </label>
            <label htmlFor={ids.b} className="text-sm">
              Latest day for the switch
              <input id={ids.b} type="date" min={f.from || m3.window_first_day} max={m3.window_last_day} value={f.to} onChange={set("to")} className={FIELD} required />
            </label>
          </div>
          <label htmlFor={ids.t} className="block text-sm">
            Anything we should know (optional)
            <textarea id={ids.t} rows={3} maxLength={1000} value={f.note} onChange={set("note")} className={`${FIELD} py-2`} />
          </label>
          {(slip || save.isError) && (
            <p role="alert" className="text-sm text-destructive">{slip ?? m3ErrorText(save.error)}</p>
          )}
          <div className="flex flex-wrap items-center gap-3">
            <button type="submit" disabled={save.isPending} className={`${BTN} bg-primary text-primary-foreground`}>
              {save.isPending ? "Saving…" : "Save my details"}
            </button>
            {m3.answers && (
              <button type="button" onClick={() => { setEditing(false); setSlip(null); setF(initialAnswers(m3)); }} className={`${BTN} border border-border text-foreground`}>
                Cancel
              </button>
            )}
            {m3.answers && <span className="text-xs text-muted-foreground">You can change these {m3.answers_left} more {m3.answers_left === 1 ? "time" : "times"}.</span>}
          </div>
        </form>
      )}
    </section>
  );
}

function PlanCard({ dealId, m3 }: { dealId: string; m3: MoveInM3 }) {
  const reply = useMoveInPlanReply();
  const [asking, setAsking] = useState(false);
  const [note, setNote] = useState("");
  const [slip, setSlip] = useState<string | null>(null);
  const noteId = useId();
  const last = m3.last_reply;

  const accept = () => {
    setSlip(null);
    reply.mutate({ id: dealId, reply: "accept", note: "" });
  };
  const sendChange = (e: { preventDefault: () => void }) => {
    e.preventDefault();
    const bad = changeNoteError(note);
    setSlip(bad);
    if (bad) return;
    reply.mutate({ id: dealId, reply: "change", note: note.trim() }, { onSuccess: () => { setAsking(false); setNote(""); } });
  };

  return (
    <section aria-label="Your written plan" className="space-y-3 rounded-xl border p-4">
      <h3 className="text-base font-semibold tracking-tight">Your written plan</h3>

      {last?.reply === "accept" && <p className="text-sm text-success">You accepted the plan. We are preparing your new mailboxes.</p>}
      {m3.change_pending && last?.reply === "change" && (
        <p className="text-sm">
          You asked for a change. We will send you an updated plan. You can still accept the plan as it is.
          {last.note ? <span className="block text-muted-foreground">Your request: {last.note}</span> : null}
        </p>
      )}

      {m3.can_reply && (
        <>
          <p className="text-sm text-muted-foreground">
            We emailed you the written plan for your move. Read it, then accept it or tell us what to change. Nothing is copied or switched before you accept.
          </p>
          {!asking && (
            <div className="flex flex-wrap gap-3">
              <button type="button" onClick={accept} disabled={reply.isPending} className={`${BTN} bg-primary text-primary-foreground`}>
                {reply.isPending ? "Saving…" : "Accept the plan"}
              </button>
              {m3.can_ask_change && (
                <button type="button" onClick={() => { setAsking(true); setSlip(null); }} disabled={reply.isPending} className={`${BTN} border border-border text-foreground`}>
                  Ask for a change
                </button>
              )}
            </div>
          )}
          {asking && (
            <form onSubmit={sendChange} noValidate className="space-y-3">
              <label htmlFor={noteId} className="block text-sm">
                What should we change?
                <textarea id={noteId} rows={3} maxLength={1000} value={note} onChange={(e) => setNote(e.target.value)} className={`${FIELD} py-2`} required />
              </label>
              <div className="flex flex-wrap gap-3">
                <button type="submit" disabled={reply.isPending} className={`${BTN} bg-primary text-primary-foreground`}>
                  {reply.isPending ? "Sending…" : "Send my request"}
                </button>
                <button type="button" onClick={() => { setAsking(false); setSlip(null); }} className={`${BTN} border border-border text-foreground`}>
                  Cancel
                </button>
              </div>
            </form>
          )}
          {(slip || reply.isError) && <p role="alert" className="text-sm text-destructive">{slip ?? m3ErrorText(reply.error)}</p>}
        </>
      )}
    </section>
  );
}

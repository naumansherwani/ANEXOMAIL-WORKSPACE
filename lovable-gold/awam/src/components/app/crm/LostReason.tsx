/**
 * A lost deal asks for its reason before it moves (SQL E294, plan CEN-5). The engine decides whether a reason is needed: only when it answers so does this
 * form open. Until the reason is sent the card stays where it is; closing the form moves nothing.
 */
import { useState } from "react";

import { Sheet, SheetContent, SheetDescription, SheetHeader, SheetTitle } from "@/components/ui/sheet";
import { Btn, Read, Text } from "@/components/app/tools/kit";
import type { ApiError } from "@/lib/api";
import { list, str, useDoor } from "@/lib/tool-doors";

export type LostAsk = { id: string; title: string; stage: string };
export type WithReason = { reason?: string; words?: string };
/** Does this refusal ask for a reason? Every other refusal is shown as it is. */
export const asksReason = (e: ApiError) => e.code === "a_reason_is_needed";

export function LostReason({ ask, busy, close, send }: { ask: LostAsk | null; busy: boolean; close: () => void; send: (ask: LostAsk, why: WithReason) => void }) {
  return (
    <Sheet open={!!ask} onOpenChange={(o) => { if (!o) close(); }}>
      <SheetContent side="right" className="w-full overflow-y-auto sm:max-w-md">
        <SheetHeader>
          <SheetTitle>Why was this deal lost?</SheetTitle>
          <SheetDescription>{ask ? `“${ask.title}” moves after you choose a reason. Your reports count these reasons.` : ""}</SheetDescription>
        </SheetHeader>
        {ask ? <Why key={ask.id} busy={busy} send={(w) => send(ask, w)} /> : null}
      </SheetContent>
    </Sheet>
  );
}

function Why({ busy, send }: { busy: boolean; send: (why: WithReason) => void }) {
  const q = useDoor("crm.settings.view"), [key, setKey] = useState(""), [words, setWords] = useState("");
  const needWords = key === "other", ready = !!key && (!needWords || words.trim().length > 2);
  return (
    <div className="mt-ax-4 px-4 pb-6">
      <Read q={q} isEmpty={(d) => !list(d.reasons).some((r) => r.on)} empty="Your company has no reason switched on. An owner or an admin can switch one on in CRM Settings.">
        {(d) => (
          <form className="grid gap-ax-4" onSubmit={(e) => { e.preventDefault(); if (ready) send({ reason: key, words: words.trim() || undefined }); }}>
            <fieldset className="grid gap-2">
              <legend className="sr-only">Reason</legend>
              {list(d.reasons).filter((r) => r.on).map((r) => (
                <label key={str(r.key)} className="ax-tap flex min-h-11 cursor-pointer items-center gap-3 rounded-[10px] border border-border px-3 text-[14px] text-foreground has-[:checked]:border-primary">
                  <input type="radio" name="lost-reason" value={str(r.key)} checked={key === r.key} onChange={() => setKey(str(r.key))} className="size-4 accent-current" />
                  <span className="min-w-0 break-words">{str(r.words)}</span>
                </label>
              ))}
            </fieldset>
            <Text label={needWords ? "What was it?" : "More, if you want"} area max={240} value={words} set={setWords} hint="Up to 240 letters." />
            <Btn strong type="submit" disabled={busy || !ready}>{busy ? "Moving…" : "Move to Lost"}</Btn>
          </form>
        )}
      </Read>
    </div>
  );
}

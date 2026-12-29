/** Four short steps for the owner of a new company: your look, a first client, a first deal, your team. Each can be left out. */
import { useState } from "react";

import { CaptureLead, OpenDealForm } from "@/components/app/crm/CrmCapture";
import { Btn, Grid, Said, Text } from "@/components/app/tools/kit";
import { Dialog, DialogContent, DialogDescription, DialogTitle } from "@/components/ui/dialog";
import { useAuth } from "@/lib/auth";
import { useFirstRun } from "@/lib/first-run";
import { useTeamMutations } from "@/lib/team";
import { useAct, usePack } from "@/lib/tool-doors";
import { cn } from "@/lib/utils";

function Look({ next }: { next: () => void }) {
  const { act, busy, said } = useAct(), [name, setName] = useState(""), [colour, setColour] = useState("#1b2f66"), [logo, setLogo] = useState("");
  const pick = (file?: File) => { if (!file) return; const r = new FileReader(); r.onload = () => setLogo(String(r.result)); r.readAsDataURL(file); };
  return (
    <div className="grid gap-3">
      <Said said={said} />
      <Grid>
        <Text label="Company name on your client page" value={name} set={setName} max={80} />
        <Text label="Colour" type="color" value={colour} set={setColour} />
        <label className="grid gap-1 text-[13px] font-semibold text-foreground">Logo<input type="file" accept="image/png,image/webp,image/jpeg" onChange={(e) => pick(e.target.files?.[0])} className="ax-tap text-[13px]" /></label>
      </Grid>
      <div><Btn strong disabled={busy || !name.trim()} onClick={() => void act("org.brand.set", { name: name.trim(), colour, ...(logo ? { logo } : {}) }, "Saved.").then((x) => x && next())}>Save and continue</Btn></div>
    </div>
  );
}

function Team({ orgId, next }: { orgId: string; next: () => void }) {
  const { invite } = useTeamMutations(orgId), [mails, setMails] = useState("");
  const list = mails.split(/[\s,;]+/).map((x) => x.trim().toLowerCase()).filter((x) => x.includes("@"));
  return (
    <div className="grid gap-3">
      {invite.error ? <p role="alert" className="text-[13px] font-semibold text-foreground">{invite.error.message}</p> : null}
      <Text label="Email addresses of your colleagues, one on each line" area value={mails} set={setMails} max={4000} />
      <div><Btn strong disabled={invite.isPending || !list.length} onClick={() => invite.mutate({ emails: list, role: "member" }, { onSuccess: next })}>Send invitations and finish</Btn></div>
    </div>
  );
}

export function FirstRun() {
  const { session, organisation } = useAuth(), pack = usePack();
  const crm = pack.has("crm.visual_kanban_sales_pipeline_drag_deals_between");
  const run = useFirstRun(Boolean(session) && organisation?.role === "owner" && crm);
  const s = run.state;
  if (!s || !organisation) return null;
  const brand = pack.has("crm.portal_branding_with_your_company_logo_and");
  const steps = [
    ...(brand ? [{ n: 0, title: "Your logo and colour", hint: "Your clients see them on their own page." }] : []),
    { n: 1, title: "Your first client", hint: "A name and an email address are enough." },
    { n: 2, title: "Your first deal", hint: "What you are selling, and to whom." },
    { n: 3, title: "Your team", hint: "Invite the people who will work with you." },
  ];
  const at = Math.max(0, steps.findIndex((x) => x.n >= s.step)), cur = steps[at]!;
  const next = () => { const n = steps[at + 1]; if (n) run.go(n.n); else run.go(4, true); };
  return (
    <Dialog open onOpenChange={(o) => { if (!o) run.go(4, true); }}>
      <DialogContent className="max-h-[90dvh] max-w-2xl overflow-y-auto" data-first-run="">
        <p className="ax-caption text-muted-foreground">Step {at + 1} of {steps.length}</p>
        <ol className="grid grid-cols-2 gap-2 sm:grid-cols-4" aria-label="Setup steps">
          {steps.map((x, i) => <li key={x.n} aria-current={i === at ? "step" : undefined} className={cn("rounded-[10px] border px-3 py-2 text-[12px] font-semibold", i === at ? "border-primary bg-primary/15 text-foreground" : "border-border text-muted-foreground")}>{i + 1}. {x.title}</li>)}
        </ol>
        <DialogTitle>{cur.title}</DialogTitle>
        <DialogDescription>{cur.hint}</DialogDescription>
        {cur.n === 0 ? <Look next={next} /> : cur.n === 1 ? <CaptureLead /> : cur.n === 2 ? <OpenDealForm onDone={next} /> : <Team orgId={organisation.id} next={next} />}
        <div className="flex flex-wrap items-center justify-between gap-2 border-t border-border pt-3">
          <Btn onClick={() => run.go(4, true)}>Skip setup</Btn>
          <div className="flex gap-2">
            {cur.n === 1 ? <Btn strong onClick={next}>Continue</Btn> : null}
            <Btn onClick={next}>{at + 1 === steps.length ? "Skip and finish" : "Skip this step"}</Btn>
          </div>
        </div>
      </DialogContent>
    </Dialog>
  );
}

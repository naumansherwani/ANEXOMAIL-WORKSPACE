// The prominent profile photo of the Account page (his 24 Dec 2026 07:00 word: "FACBOOK JITNI BADI PROMINENT LAGY PHOTO. IS MAIN DESIGNATION ADD KERO").
// 176 px on a computer (Facebook's desktop size), 144 px on a phone; the 720 px picture from the vault, drawn only after the kernel checked both hashes.
// Under it the name and the designation, which the person sets here (shown to colleagues of the same company).
import { useEffect, useState } from "react";
import { Camera, Pencil } from "lucide-react";
import { Button } from "@/components/ui/button";
import { Input } from "@/components/ui/input";
import { notify } from "@/lib/notify";
import { loadPicture, setDesignation } from "@/lib/photo-vault";
import { DESIGNATION_MAX, designationClean, vaultWords } from "@/lib/photo-vault-pure";

export function ProfileHero({ name, address, smallUrl, version, onChangePhoto }: { name: string; address: string; smallUrl?: string | null; version: string; onChangePhoto: () => void }) {
  const [big, setBig] = useState<string | null>(null);
  const [title, setTitle] = useState<string>("");
  const [editing, setEditing] = useState(false);
  const [draft, setDraft] = useState("");
  const [busy, setBusy] = useState(false);
  useEffect(() => {
    let url: string | null = null, live = true;
    void loadPicture("big").then((r) => { if (!live) { if (r.url) URL.revokeObjectURL(r.url); return; } url = r.url; setBig(r.url); setTitle(r.designation ?? ""); });
    return () => { live = false; if (url) URL.revokeObjectURL(url); };
  }, [version]);
  const src = big ?? smallUrl ?? null;
  const save = async () => {
    const t = designationClean(draft); if (t === null) { notify.failed("Designation not saved", { description: vaultWords("bad_designation") }); return; }
    setBusy(true);
    try { await setDesignation(t); setTitle(t); setEditing(false); notify.done("Designation saved", t ? "Your colleagues now see it under your photo." : "Your designation is removed."); }
    catch (e) { notify.failed("Designation not saved", { description: e instanceof Error && e.message ? e.message : "Try again." }); }
    finally { setBusy(false); }
  };
  return (
    <div className="flex flex-col items-center gap-ax-3 text-center sm:flex-row sm:items-end sm:text-left" data-ax-profile-hero="">
      <button type="button" aria-label="Change profile photo" onClick={onChangePhoto}
        className="group relative size-36 shrink-0 overflow-hidden rounded-full border-4 border-card bg-secondary shadow-lg ring-1 ring-border sm:size-44">
        {src ? <img src={src} alt="" width={176} height={176} decoding="async" className="size-full object-cover" data-ax-photo-size={big ? "big" : "small"} />
             : <span className="flex size-full items-center justify-center text-5xl font-semibold text-muted-foreground">{(name || "?").slice(0, 1).toUpperCase()}</span>}
        <span className="absolute bottom-2 right-2 flex size-11 items-center justify-center rounded-full border border-border bg-background/90 text-foreground opacity-90 group-hover:opacity-100"><Camera className="size-5" /></span>
      </button>
      <div className="min-w-0 flex-1 space-y-1">
        <p className="text-xl font-semibold text-foreground">{name || "—"}</p>
        {editing ? (
          <form className="flex flex-wrap items-center gap-2" onSubmit={(e) => { e.preventDefault(); void save(); }}>
            <label htmlFor="designation" className="sr-only">Designation</label>
            <Input id="designation" autoFocus value={draft} maxLength={DESIGNATION_MAX} placeholder="For example: Head of Finance" onChange={(e) => setDraft(e.target.value)} className="min-h-11 max-w-xs" />
            <Button type="submit" disabled={busy} className="min-h-11">Save</Button>
            <Button type="button" variant="ghost" className="min-h-11" onClick={() => setEditing(false)}>Cancel</Button>
          </form>
        ) : (
          <button type="button" onClick={() => { setDraft(title); setEditing(true); }} className="inline-flex min-h-11 items-center gap-1.5 text-sm text-muted-foreground hover:text-foreground" data-ax-designation="">
            {title || "Add your designation"} <Pencil className="size-3.5" />
          </button>
        )}
        <p className="ax-caption break-all">{address}</p>
      </div>
    </div>
  );
}

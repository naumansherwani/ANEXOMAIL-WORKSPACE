// AWAM PROFILE PHOTO dialog (his 24 Dec 2026 06:22 word: "HUB MAIN PHOTO UPLOAD KE KYA CODES HAIN DEKHO COPY KERO AUR AWAM MAIN MOLD KER KE LAGAO").
// The Resolution Hub screens (Profile and photo, Move and zoom, Saving, Saved, a plain refusal) written again for the awam site in its own colours:
// camera button, drop a picture, drag and zoom in a round frame, four arrows, Auto fit, live preview that equals the saved picture, four saving steps.
// Nothing is imported from the Hub. The chosen picture is read only in this browser; only one small copy is sent.
import { useCallback, useEffect, useRef, useState } from "react";
import { ArrowDown, ArrowLeft, ArrowRight, ArrowUp, Camera, Trash2, Upload } from "lucide-react";
import { Button } from "@/components/ui/button";
import { Dialog, DialogContent, DialogDescription, DialogHeader, DialogTitle } from "@/components/ui/dialog";
import { ACCEPT, UPLOAD_WORDS, ZOOM_MAX, ZOOM_MIN, clampZoom, dragCrop, initials, type Crop } from "@/lib/profile-photo-pure";
import { autoCrop, openPicture, paint, removePhoto, savePhoto, shrinkToDataUrl } from "@/lib/profile-photo";
import { putPhoto, removeVaultPhoto } from "@/lib/photo-vault";

type View = "start" | "crop" | "saving" | "done" | "error";
const VIEW = 300;
export const PHOTO_STEPS = ["Made smaller on this device, location data removed", "Sending it safely", "Checking it", "Saved"] as const;

export function ProfilePhotoDialog({ open, onOpenChange, name, avatarUrl, onSaved }: { open: boolean; onOpenChange: (v: boolean) => void; name: string; avatarUrl?: string | null; onSaved: () => void | Promise<void> }) {
  const [view, setView] = useState<View>("start"), [msg, setMsg] = useState(""), [busy, setBusy] = useState(false), [step, setStep] = useState(1), [over, setOver] = useState(false);
  const [crop, setCrop] = useState<Crop>({ zoom: 1.4, cx: 0.5, cy: 0.5 });
  const bmp = useRef<ImageBitmap | null>(null), input = useRef<HTMLInputElement>(null), cBig = useRef<HTMLCanvasElement>(null), cA = useRef<HTMLCanvasElement>(null), cB = useRef<HTMLCanvasElement>(null), drag = useRef<{ x: number; y: number } | null>(null);
  const has = Boolean(avatarUrl);

  const reset = useCallback(() => { bmp.current?.close(); bmp.current = null; setView("start"); setMsg(""); setBusy(false); setStep(1); setCrop({ zoom: 1.4, cx: 0.5, cy: 0.5 }); }, []);
  useEffect(() => { if (!open) reset(); }, [open, reset]);
  useEffect(() => { if (view !== "crop") return; paint(cBig.current, bmp.current, crop, VIEW * 2); paint(cA.current, bmp.current, crop, 144); paint(cB.current, bmp.current, crop, 72); }, [view, crop]);

  const choose = useCallback(async (f: File | null | undefined) => {
    try { const b = await openPicture(f); bmp.current?.close(); bmp.current = b; setCrop(await autoCrop(b)); setView("crop"); }
    catch (e) { setMsg(e instanceof Error ? e.message : "That picture could not be read. Choose another one."); setView("error"); }
  }, []);
  const save = async () => {
    const b = bmp.current; if (!b || busy) return; setBusy(true); setView("saving"); setStep(1);
    try { setStep(2); if ((await putPhoto(b, crop)) === "old") await savePhoto(await shrinkToDataUrl(b, crop)); setStep(3); await onSaved(); setStep(4); bmp.current?.close(); bmp.current = null; setView("done"); }
    catch (e) { setMsg(e instanceof Error && e.message ? e.message : "The photo was not saved. Try again."); setView("error"); }
    finally { setBusy(false); }
  };
  const remove = async () => {
    if (busy) return; setBusy(true);
    try { if ((await removeVaultPhoto()) === "old") await removePhoto(); await onSaved(); setMsg(""); setView("start"); }
    catch (e) { setMsg(e instanceof Error && e.message ? e.message : "The photo was not removed. Try again."); setView("error"); }
    finally { setBusy(false); }
  };
  const moveBy = (dx: number, dy: number) => { const b = bmp.current; if (b) setCrop((c) => dragCrop(c, dx, dy, b.width, b.height, VIEW)); };
  const title = view === "crop" ? "Move and zoom" : view === "saving" ? "Saving your photo" : "Profile and photo";
  const row = "flex min-h-11 w-full items-center gap-3 rounded-xl border border-border bg-secondary/40 px-3.5 text-left text-sm hover:bg-secondary disabled:cursor-not-allowed disabled:opacity-45";

  return (
    <Dialog open={open} onOpenChange={(v) => { if (!busy) onOpenChange(v); }}>
      <DialogContent className="max-h-[calc(100dvh-24px)] max-w-[560px] overflow-y-auto" data-ax-photo-dialog="">
        <DialogHeader><DialogTitle>{title}</DialogTitle><DialogDescription className="sr-only">Choose, move and save your profile photo.</DialogDescription></DialogHeader>
        <input ref={input} type="file" accept={ACCEPT.join(",")} hidden onChange={(e) => { const f = e.target.files?.[0]; e.target.value = ""; void choose(f); }} />

        {(view === "start" || view === "done") && (
          <div className="grid gap-4" onDragOver={(e) => { e.preventDefault(); setOver(true); }} onDragLeave={() => setOver(false)} onDrop={(e) => { e.preventDefault(); setOver(false); void choose(e.dataTransfer.files?.[0]); }}>
            <div className="flex flex-wrap items-center gap-4">
              <div className="relative size-28 shrink-0">
                <div className="size-28 overflow-hidden rounded-full border border-border bg-secondary">
                  {avatarUrl ? <img src={avatarUrl} alt="" className="size-28 object-cover" /> : <span className="flex size-28 items-center justify-center text-2xl font-semibold text-muted-foreground">{initials(name)}</span>}
                </div>
                <button type="button" aria-label="Change profile photo" onClick={() => input.current?.click()} className="absolute -bottom-1.5 -right-1.5 grid size-11 place-items-center rounded-full border border-border bg-card text-foreground shadow"><Camera className="size-5" /></button>
              </div>
              <div className="grid min-w-0 flex-1 gap-1">
                <span className="break-words font-semibold">{name}</span>
                <span className="text-xs text-muted-foreground" role="status">{view === "done" ? "Photo saved. It now shows on your account button." : has ? "Your photo shows on your account button." : "No photo yet. Your initials show instead."}</span>
              </div>
            </div>
            <div className="grid gap-2">
              <button type="button" className={row} onClick={() => input.current?.click()}><Upload className="size-5" />{has ? "Change profile photo" : "Upload a photo"}</button>
              <button type="button" className={row} disabled={!has || busy} onClick={() => void remove()}><Trash2 className="size-5" />Remove current photo</button>
            </div>
            <div data-over={over ? "1" : "0"} className={"rounded-xl border border-dashed p-3 text-center text-xs text-muted-foreground " + (over ? "border-primary bg-primary/10" : "border-border")}>Or drop a picture here. JPG, PNG or WebP, up to {UPLOAD_WORDS}.</div>
            <p className="text-xs leading-relaxed text-muted-foreground">Your picture is made smaller on this device and the location data is removed; the original is never sent.</p>
            <div><Button type="button" variant="outline" className="min-h-11" onClick={() => onOpenChange(false)}>Close</Button></div>
          </div>
        )}

        {view === "crop" && (
          <div className="grid gap-4">
            <div
              tabIndex={0} role="img" aria-label="Your picture. Drag it, or use the arrow keys, to move it."
              className="relative mx-auto aspect-square w-full max-w-[300px] cursor-grab touch-none overflow-hidden rounded-xl border border-border bg-background focus-visible:outline focus-visible:outline-2 focus-visible:outline-offset-2 focus-visible:outline-ring active:cursor-grabbing"
              onPointerDown={(e) => { (e.currentTarget as HTMLElement).setPointerCapture(e.pointerId); drag.current = { x: e.clientX, y: e.clientY }; }}
              onPointerMove={(e) => { const d = drag.current; if (!d) return; const r = (e.currentTarget as HTMLElement).getBoundingClientRect(), k = VIEW / r.width; moveBy((e.clientX - d.x) * k, (e.clientY - d.y) * k); drag.current = { x: e.clientX, y: e.clientY }; }}
              onPointerUp={() => { drag.current = null; }} onPointerCancel={() => { drag.current = null; }}
              onWheel={(e) => setCrop((c) => ({ ...c, zoom: clampZoom(c.zoom - e.deltaY / 400) }))}
              onKeyDown={(e) => { const s = e.shiftKey ? 24 : 8, m: Record<string, [number, number]> = { ArrowLeft: [s, 0], ArrowRight: [-s, 0], ArrowUp: [0, s], ArrowDown: [0, -s] }; const v = m[e.key]; if (v) { e.preventDefault(); moveBy(v[0], v[1]); } }}
            >
              <canvas ref={cBig} className="block size-full" />
              <span aria-hidden="true" className="pointer-events-none absolute inset-0" style={{ background: "radial-gradient(circle at 50% 50%, transparent 0 47%, rgba(5,10,28,.72) 47.6%)" }} />
              <span aria-hidden="true" className="pointer-events-none absolute inset-[6%] rounded-full ring-1 ring-white/70" />
            </div>
            <label className="flex items-center gap-2.5 text-muted-foreground">
              <span className="text-xs">Smaller</span>
              <input type="range" className="min-h-11 flex-1 accent-primary" min={ZOOM_MIN} max={ZOOM_MAX} step={0.05} value={crop.zoom} aria-label="Zoom" onChange={(e) => setCrop((c) => ({ ...c, zoom: clampZoom(Number(e.target.value)) }))} />
              <span className="text-xs">Bigger</span>
            </label>
            <div className="flex flex-wrap items-center gap-3 text-xs text-muted-foreground"><span>How it looks:</span><canvas ref={cA} className="size-[72px] rounded-full ring-1 ring-border" aria-hidden="true" /><canvas ref={cB} className="size-9 rounded-full ring-1 ring-border" aria-hidden="true" /><span>big and on your account button</span></div>
            <div className="flex justify-center gap-2.5" role="group" aria-label="Move the picture">
              {([["left", ArrowLeft, 40, 0], ["up", ArrowUp, 0, 40], ["down", ArrowDown, 0, -40], ["right", ArrowRight, -40, 0]] as const).map(([n, Icon, dx, dy]) => (
                <Button key={n} type="button" variant="outline" size="icon" className="size-11" aria-label={"Move " + n} onClick={() => moveBy(dx, dy)}><Icon className="size-5" /></Button>
              ))}
            </div>
            <div className="flex justify-center"><Button type="button" variant="outline" className="min-h-11" onClick={() => { const b = bmp.current; if (b) void autoCrop(b).then(setCrop); }}>Auto fit</Button></div>
            <p className="text-xs leading-relaxed text-muted-foreground">The frame fits itself to your picture when you choose it. Auto fit does it again. Drag the picture in any direction, or use the four arrows.</p>
            <div className="flex flex-wrap gap-2">
              <Button type="button" className="min-h-11" onClick={() => void save()}>Save photo</Button>
              <Button type="button" variant="outline" className="min-h-11" onClick={() => input.current?.click()}>Choose another</Button>
              <Button type="button" variant="ghost" className="min-h-11" onClick={reset}>Cancel</Button>
            </div>
          </div>
        )}

        {view === "saving" && (
          <div className="grid gap-4">
            <ol className="grid gap-2.5">
              {PHOTO_STEPS.map((t, i) => (
                <li key={t} className={"flex min-h-8 items-center gap-2.5 " + (i + 1 < step ? "" : i + 1 === step ? "" : "opacity-50")}>
                  <b className={"grid size-[22px] place-items-center rounded-full border text-xs " + (i + 1 <= step ? "border-primary bg-primary/20" : "border-border")}>{i + 1}</b>{t}
                </li>
              ))}
            </ol>
            <div className="h-1.5 overflow-hidden rounded-full bg-secondary" role="progressbar" aria-valuemin={0} aria-valuemax={100} aria-valuenow={step * 25}><i className="block h-full bg-primary transition-[width] motion-reduce:transition-none" style={{ width: `${step * 25}%` }} /></div>
            <p className="text-xs text-muted-foreground" role="status">Please keep this window open. The picture you chose is never sent, only the smaller copy.</p>
          </div>
        )}

        {view === "error" && (
          <div className="grid gap-4">
            <div className="rounded-xl border border-destructive/50 bg-destructive/10 p-3 leading-relaxed" role="alert">{msg}</div>
            <button type="button" className={row} onClick={() => input.current?.click()}><Upload className="size-5" />Choose another picture</button>
            <div className="flex flex-wrap gap-2"><Button type="button" variant="outline" className="min-h-11" onClick={reset}>Back</Button><Button type="button" variant="ghost" className="min-h-11" onClick={() => onOpenChange(false)}>Close</Button></div>
          </div>
        )}
      </DialogContent>
    </Dialog>
  );
}

// HUB PART 3f PROFILE PHOTO (SIDE: RESOLUTION HUB), the screens of his picked demo (8 Dec 2026 20:50, PROFILE-PHOTO-SCREENS-DEMO-08DEC.html): 1 Profile and photo, 2 Move and zoom, 3 Saving, 4 Saved (change or remove), 5 a plain refusal.
// Taken from Facebook and Instagram (camera button, drag and zoom in a round crop, live preview that equals the saved picture), in Hub words, Hub dialog look and 44 px buttons. React 19 + TypeScript over the Rust kernel doors (desk_photo.ts).
// The chosen picture is read only in this browser: it is drawn on a canvas for the preview (no blob: address, so the page policy stays strict), shrunk to two small copies, and only those leave. Esc closes. Opens from the account menu or Settings > Personal (event "desk-photo").
import { useCallback, useEffect, useRef, useState } from "react";
import { DeskAvatar, PHOTO_AV_CSS } from "./DeskAvatar";
import { autoCrop } from "./desk_photo_auto";
import { ACCEPT, UPLOAD_WORDS, marginColour, ZOOM_MAX, ZOOM_MIN, drawRect, clampMove, clampZoom, cropBox, dragCrop, pickProblem, pixelProblem, sniffMatches, type Crop } from "./desk_photo_pure";
import { removePhoto, shrink, uploadPhoto } from "./desk_photo";
import { photoVersionOf, refreshPhotos } from "./desk_photo_store";

export const PHOTO_EVENT = "desk-photo";
type View = "start" | "crop" | "saving" | "done" | "error";
const VIEW = 300;   // the square preview on screen, in CSS pixels
const CSS = PHOTO_AV_CSS + `
.dph-back{position:fixed;inset:0;z-index:70;background:rgba(5,9,16,.62);display:flex;align-items:center;justify-content:center;padding:12px 16px;overflow:hidden}   /* the backdrop never scrolls by itself: its own bar was the second bar, and a click on it closed the window */
.dph-box{width:min(560px,100%);max-height:calc(100dvh - 24px);overflow-y:auto;overscroll-behavior:contain;position:relative;display:flex;flex-direction:column;background:#0E1626;border:1px solid rgba(143,184,255,.35);border-radius:16px;box-shadow:0 24px 80px rgba(0,0,0,.55);color:#E8EEF9;font-family:inherit}
.dph-h{position:sticky;top:0;z-index:2;background:#0E1626;border-radius:16px 16px 0 0;margin:0;padding:16px 18px 8px;font-size:15px;font-weight:600;cursor:grab;touch-action:none;user-select:none;display:flex;align-items:center;gap:10px}.dph-h:active{cursor:grabbing}.dph-h:focus-visible{outline:2px solid #BFD6FF;outline-offset:-2px;border-radius:14px}.dph-grip{width:18px;height:18px;opacity:.7;flex:none}
.dph-in{padding:4px 18px 18px;display:grid;gap:14px}
.dph-top{display:flex;gap:18px;align-items:center;flex-wrap:wrap}
.dph-big{position:relative;width:112px;height:112px;flex:none}
.dph-cam{position:absolute;right:-6px;bottom:-6px;width:44px;height:44px;border-radius:50%;border:1px solid rgba(160,200,255,.6);background:#101a33;color:#e9ecf3;display:grid;place-items:center;cursor:pointer}
.dph-cam svg,.dph-row svg{width:20px;height:20px;flex:none}
.dph-side{display:grid;gap:6px;min-width:0;flex:1 1 200px}.dph-name{font-weight:600;font-size:15px;overflow-wrap:anywhere}.dph-role{color:#9AA7BD;font-size:12px}
.dph-list{display:grid;gap:8px}
.dph-row{display:flex;align-items:center;gap:12px;min-height:44px;padding:0 14px;border-radius:12px;border:1px solid rgba(160,200,255,.28);background:rgba(120,170,255,.08);color:inherit;font:inherit;cursor:pointer;text-align:left}
.dph-row[disabled]{opacity:.45;cursor:not-allowed}
.dph-drop{border:1px dashed rgba(160,200,255,.45);border-radius:14px;padding:12px;color:#9AA7BD;font-size:12px;text-align:center}.dph-drop[data-over="1"]{border-color:#8FB8FF;background:rgba(143,184,255,.1)}
.dph-rule{margin:0;font-size:12px;color:#9AA7BD;line-height:1.5}
.dph-crop{position:relative;width:min(100%,${VIEW}px);aspect-ratio:1;margin:0 auto;border-radius:12px;overflow:hidden;background:#0a1226;cursor:grab;border:1px solid rgba(143,184,255,.3);touch-action:none}
.dph-pad{display:flex;justify-content:center;gap:10px}.dph-arrow{width:44px;height:44px;display:grid;place-items:center;border:1px solid var(--line);border-radius:12px;background:rgba(255,255,255,.05);color:inherit;cursor:pointer}.dph-arrow:hover{background:rgba(255,255,255,.1)}.dph-arrow svg{width:20px;height:20px}
.dph-crop:active{cursor:grabbing}.dph-crop:focus-visible{outline:2px solid #BFD6FF;outline-offset:2px}
.dph-crop canvas{display:block;width:100%;height:100%}
.dph-crop::after{content:"";position:absolute;inset:0;background:radial-gradient(circle at 50% 50%,transparent 0 47%,rgba(5,10,28,.78) 47.6%);pointer-events:none}
.dph-crop::before{content:"";position:absolute;inset:6%;border-radius:50%;box-shadow:0 0 0 1px rgba(245,248,251,.7),0 0 18px rgba(74,118,196,.6);z-index:2;pointer-events:none}
.dph-z{display:flex;align-items:center;gap:10px;color:#9AA7BD}.dph-z svg{width:16px;height:16px;flex:none}.dph-z input{flex:1;min-height:44px;accent-color:#8FB8FF}
.dph-prev{display:flex;align-items:center;gap:14px;color:#9AA7BD;font-size:12px;flex-wrap:wrap}.dph-prev canvas{display:block;border-radius:50%;box-shadow:inset 0 0 0 1px rgba(245,248,251,.55),0 0 12px rgba(74,118,196,.55)}
.dph-btns{display:flex;flex-wrap:wrap;gap:8px}
.dph-btn{min-height:44px;padding:0 18px;border-radius:12px;border:1px solid rgba(160,200,255,.5);background:rgba(120,170,255,.16);color:inherit;font:inherit;cursor:pointer}.dph-btn.go{border-color:#8FB8FF;background:rgba(143,184,255,.12)}.dph-btn[disabled]{opacity:.5;cursor:not-allowed}
.dph-steps{list-style:none;margin:0;padding:0;display:grid;gap:10px}.dph-steps li{display:flex;gap:10px;align-items:center;min-height:32px}
.dph-steps b{width:22px;height:22px;border-radius:50%;display:grid;place-items:center;font-size:12px;flex:none;border:1px solid rgba(160,200,255,.5)}
.dph-steps .ok b{background:rgba(143,184,255,.2);border-color:#8FB8FF}.dph-steps .now b{border-color:#8FB8FF;box-shadow:0 0 10px rgba(143,184,255,.6)}.dph-steps .wait{opacity:.5}
.dph-bar{height:6px;border-radius:99px;background:rgba(160,200,255,.18);overflow:hidden}.dph-bar i{display:block;height:100%;background:linear-gradient(90deg,#2c4f93,#8FB8FF);transition:width .3s}
.dph-err{border:1px solid rgba(255,150,150,.5);background:rgba(255,120,120,.08);border-radius:12px;padding:12px 14px;line-height:1.5}
@media (prefers-reduced-motion:reduce){.dph-bar i{transition:none}}
@media (forced-colors:active){.dph-box{border:2px solid CanvasText}}
`;
const Cam = () => <svg viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="1.8" strokeLinecap="round" strokeLinejoin="round" aria-hidden="true"><path d="M4 8h3l1.5-2h7L17 8h3v11H4z" /><circle cx="12" cy="13" r="3.5" /></svg>;
const Up = () => <svg viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="1.8" strokeLinecap="round" strokeLinejoin="round" aria-hidden="true"><path d="M12 16V5M7 10l5-5 5 5M5 19h14" /></svg>;
const Bin = () => <svg viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="1.8" strokeLinecap="round" strokeLinejoin="round" aria-hidden="true"><path d="M5 7h14M10 7V5h4v2M7 7l1 12h8l1-12" /></svg>;
const draw = (c: HTMLCanvasElement | null, bmp: ImageBitmap | null, crop: Crop, px: number) => {
  if (!c || !bmp) return; c.width = px; c.height = px; const g = c.getContext("2d"); if (!g) return;
  const { sx, sy, side } = cropBox(bmp.width, bmp.height, crop); g.fillStyle = marginColour(crop); g.fillRect(0, 0, px, px); g.imageSmoothingQuality = "high"; { const r = drawRect(bmp.width, bmp.height, { sx, sy, side }, px); if (r.sw > 0 && r.sh > 0) g.drawImage(bmp, r.x, r.y, r.sw, r.sh, r.dx, r.dy, r.dw, r.dh); }
};

export function DeskPhotoDialog({ me }: { me: { id?: string; name: string | null; email: string; role: string } }) {
  const [open, setOpen] = useState(false), [view, setView] = useState<View>("start"), [msg, setMsg] = useState(""), [over, setOver] = useState(false), [busy, setBusy] = useState(false), [step, setStep] = useState(1);
  const [crop, setCrop] = useState<Crop>({ zoom: 1.4, cx: 0.5, cy: 0.5 }), [pos, setPos] = useState({ x: 0, y: 0 }), grab = useRef<{ px: number; py: number; x: number; y: number; nat: { left: number; top: number; right: number; bottom: number } } | null>(null);
  const file = useRef<File | null>(null), bmp = useRef<ImageBitmap | null>(null), input = useRef<HTMLInputElement>(null), box = useRef<HTMLDivElement>(null);
  const cBig = useRef<HTMLCanvasElement>(null), cA = useRef<HTMLCanvasElement>(null), cB = useRef<HTMLCanvasElement>(null), drag = useRef<{ x: number; y: number } | null>(null);
  const has = photoVersionOf(me.id) > 0, name = me.name || me.email.split("@")[0];

  const reset = useCallback(() => { bmp.current?.close(); bmp.current = null; file.current = null; setView("start"); setMsg(""); setBusy(false); setStep(1); setCrop({ zoom: 1.4, cx: 0.5, cy: 0.5 }); }, []);
  const close = useCallback(() => { setOpen(false); reset(); setPos({ x: 0, y: 0 }); }, [reset]);
  useEffect(() => { const on = () => { reset(); setPos({ x: 0, y: 0 }); setOpen(true); }; window.addEventListener(PHOTO_EVENT, on); return () => window.removeEventListener(PHOTO_EVENT, on); }, [reset]);
  useEffect(() => { if (!open) return; const back = document.activeElement as HTMLElement | null; box.current?.querySelector<HTMLElement>("button")?.focus(); return () => back?.focus?.(); }, [open]);
  useEffect(() => { if (view !== "crop") return; draw(cBig.current, bmp.current, crop, VIEW * 2); draw(cA.current, bmp.current, crop, 144); draw(cB.current, bmp.current, crop, 64); }, [view, crop]);

  const choose = useCallback(async (f: File | null | undefined) => {
    const p = pickProblem(f); if (p || !f) { setMsg(p ?? ""); setView("error"); return; }
    try {
      if (!sniffMatches(f.type, new Uint8Array(await f.slice(0, 16).arrayBuffer()))) { setMsg("That file is not the kind of picture its name says. Choose a JPG, PNG or WebP picture."); setView("error"); return; }
      const b = await createImageBitmap(f, { imageOrientation: "from-image" }); const px = pixelProblem(b.width, b.height);
      if (px) { b.close(); setMsg(px); setView("error"); return; }
      bmp.current?.close(); bmp.current = b; file.current = f; setCrop(await autoCrop(b)); setView("crop");
    } catch { setMsg("That picture could not be read. Choose another one."); setView("error"); }
  }, []);

  const save = async () => {
    const f = file.current; if (!f || busy) return; setBusy(true); setView("saving"); setStep(1);
    try {
      const s = await shrink(f, crop); setStep(2);
      const r = await uploadPhoto(s); setStep(3);
      if (!r.ok) { setMsg(r.why); setView("error"); setBusy(false); return; }
      setStep(4); await refreshPhotos(); setBusy(false); bmp.current?.close(); bmp.current = null; file.current = null; setView("done");
    } catch (e) { setMsg(e instanceof Error && e.message && e.message !== "encode" ? e.message : "The picture could not be made smaller on this device. Try another one."); setView("error"); setBusy(false); }
  };
  const remove = async () => { if (busy) return; setBusy(true); const r = await removePhoto(); if (r.ok) { await refreshPhotos(); setMsg(""); setView("start"); } else { setMsg(r.why); setView("error"); } setBusy(false); };

  const natural = () => { const r = box.current?.getBoundingClientRect(); return r ? { left: r.left - pos.x, top: r.top - pos.y, right: r.right - pos.x, bottom: r.bottom - pos.y } : null; };
  const grabDown = (e: React.PointerEvent) => { const nat = natural(); if (!nat || e.button > 0) return; (e.currentTarget as HTMLElement).setPointerCapture(e.pointerId); grab.current = { px: e.clientX, py: e.clientY, x: pos.x, y: pos.y, nat }; };
  const grabMove = (e: React.PointerEvent) => { const g = grab.current; if (g) setPos(clampMove(g.x + e.clientX - g.px, g.y + e.clientY - g.py, g.nat, innerWidth, innerHeight)); };
  const grabKey = (e: React.KeyboardEvent) => { const s = e.shiftKey ? 48 : 16, m: Record<string, [number, number]> = { ArrowLeft: [-s, 0], ArrowRight: [s, 0], ArrowUp: [0, -s], ArrowDown: [0, s] }, v = m[e.key], nat = natural(); if (v && nat) { e.preventDefault(); e.stopPropagation(); setPos(clampMove(pos.x + v[0], pos.y + v[1], nat, innerWidth, innerHeight)); } };
  const onKey = (e: React.KeyboardEvent) => { if (e.key === "Escape" && !busy) { e.preventDefault(); close(); } };
  const moveBy = (dx: number, dy: number) => { const b = bmp.current; if (b) setCrop((c) => dragCrop(c, dx, dy, b.width, b.height, VIEW)); };
  if (!open) return null;
  const steps = ["Made smaller on this device, location data removed", "Sending it safely", "Checking it", "Saved"];
  return (
    <div className="dph-back" onPointerDown={(e) => { if (e.target === e.currentTarget && !busy && e.clientX < e.currentTarget.clientWidth && e.clientY < e.currentTarget.clientHeight) close(); }} onKeyDown={onKey}><style>{CSS}</style>
      <div className="dph-box" ref={box} style={{ transform: `translate(${pos.x}px, ${pos.y}px)` }} role="dialog" aria-modal="true" aria-label={view === "crop" ? "Move and zoom" : view === "saving" ? "Saving your photo" : "Profile and photo"}>
        <p className="dph-h" role="heading" aria-level={1} tabIndex={0} title="Drag to move this window" aria-label="Move this window. Drag it, or use the arrow keys." onPointerDown={grabDown} onPointerMove={grabMove} onPointerUp={() => { grab.current = null; }} onPointerCancel={() => { grab.current = null; }} onDoubleClick={() => setPos({ x: 0, y: 0 })} onKeyDown={grabKey}><svg className="dph-grip" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="1.8" strokeLinecap="round" strokeLinejoin="round" aria-hidden="true"><path d="M12 3v18M3 12h18M12 3l-3 3M12 3l3 3M12 21l-3-3M12 21l3-3M3 12l3-3M3 12l3 3M21 12l-3-3M21 12l-3 3" /></svg><span>{view === "crop" ? "Move and zoom" : view === "saving" ? "Saving your photo" : "Profile and photo"}</span></p>
        <input ref={input} type="file" accept={ACCEPT.join(",")} hidden onChange={(e) => { const f = e.target.files?.[0]; e.target.value = ""; void choose(f); }} />
        {(view === "start" || view === "done") && <div className="dph-in" onDragOver={(e) => { e.preventDefault(); setOver(true); }} onDragLeave={() => setOver(false)} onDrop={(e) => { e.preventDefault(); setOver(false); void choose(e.dataTransfer.files?.[0]); }}>
          <div className="dph-top"><div className="dph-big"><DeskAvatar owner={me.id} name={name} size="big" px={112} /><button type="button" className="dph-cam" aria-label="Change profile photo" onClick={() => input.current?.click()}><Cam /></button></div>
            <div className="dph-side"><span className="dph-name">{name}</span><span className="dph-role">{me.role === "owner" ? "Administrator" : "Resolution Hub"}</span>
              <span className="dph-rule" role="status">{view === "done" ? "Photo saved. It now shows on your account button." : has ? "Your photo shows on your account button." : "No photo yet. Your initials show instead."}</span></div></div>
          <div className="dph-list"><button type="button" className="dph-row" onClick={() => input.current?.click()}><Up />{has ? "Change profile photo" : "Upload a photo"}</button><button type="button" className="dph-row" disabled={!has || busy} onClick={() => void remove()}><Bin />Remove current photo</button></div>
          <div className="dph-drop" data-over={over ? "1" : "0"}>Or drop a picture here. JPG, PNG or WebP, up to {UPLOAD_WORDS}.</div>
          <p className="dph-rule">Your picture is made smaller on this device and the location data is removed; the original is never sent.</p>
          <div className="dph-btns"><button type="button" className="dph-btn" onClick={close}>Close</button></div></div>}
        {view === "crop" && <div className="dph-in">
          <div className="dph-crop" tabIndex={0} role="img" aria-label="Your picture. Drag it, or use the arrow keys, to move it."
            onPointerDown={(e) => { (e.currentTarget as HTMLElement).setPointerCapture(e.pointerId); drag.current = { x: e.clientX, y: e.clientY }; }}
            onPointerMove={(e) => { const d = drag.current; if (!d) return; const r = (e.currentTarget as HTMLElement).getBoundingClientRect(), k = VIEW / r.width; moveBy((e.clientX - d.x) * k, (e.clientY - d.y) * k); drag.current = { x: e.clientX, y: e.clientY }; }}
            onPointerUp={() => { drag.current = null; }} onPointerCancel={() => { drag.current = null; }}
            onWheel={(e) => setCrop((c) => ({ ...c, zoom: clampZoom(c.zoom - e.deltaY / 400) }))}
            onKeyDown={(e) => { const s = e.shiftKey ? 24 : 8, m: Record<string, [number, number]> = { ArrowLeft: [s, 0], ArrowRight: [-s, 0], ArrowUp: [0, s], ArrowDown: [0, -s] }; const v = m[e.key]; if (v) { e.preventDefault(); moveBy(v[0], v[1]); } }}><canvas ref={cBig} /></div>
          <label className="dph-z"><svg viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="1.8" aria-hidden="true"><rect x="7" y="7" width="10" height="10" rx="2" /></svg><input type="range" min={ZOOM_MIN} max={ZOOM_MAX} step={0.05} value={crop.zoom} aria-label="Zoom" onChange={(e) => setCrop((c) => ({ ...c, zoom: clampZoom(Number(e.target.value)) }))} /><svg viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="1.8" aria-hidden="true"><rect x="3" y="3" width="18" height="18" rx="3" /></svg></label>
          <div className="dph-prev"><span>How it looks:</span><canvas ref={cA} style={{ width: 72, height: 72 }} aria-hidden="true" /><canvas ref={cB} style={{ width: 32, height: 32 }} aria-hidden="true" /><span>big and on your account button</span></div>
          <div className="dph-pad" role="group" aria-label="Move the picture">{([["Left", "M15 5l-7 7 7 7", 40, 0], ["Up", "M5 15l7-7 7 7", 0, 40], ["Down", "M5 9l7 7 7-7", 0, -40], ["Right", "M9 5l7 7-7 7", -40, 0]] as const).map(([n, d, dx, dy]) => <button key={n} type="button" className="dph-arrow" aria-label={"Move " + n.toLowerCase()} onClick={() => moveBy(dx, dy)}><svg viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="2" strokeLinecap="round" strokeLinejoin="round" aria-hidden="true"><path d={d} /></svg></button>)}</div>
          <div className="dph-pad"><button type="button" className="dph-btn" onClick={() => { const b = bmp.current; if (b) void autoCrop(b).then(setCrop); }}>Auto fit</button></div>
          <p className="dph-rule">The frame fits itself to your picture when you choose it. Auto fit does it again. Drag the picture in any direction, or use the four arrows. Slide to the left to see the whole picture, to the right to zoom in.</p>
          <div className="dph-btns"><button type="button" className="dph-btn go" onClick={() => void save()}>Save photo</button><button type="button" className="dph-btn" onClick={() => input.current?.click()}>Choose another</button><button type="button" className="dph-btn" onClick={reset}>Cancel</button></div></div>}
        {view === "saving" && <div className="dph-in"><ol className="dph-steps">{steps.map((t, i) => <li key={t} className={i + 1 < step || (step === 4 && i === 3) ? "ok" : i + 1 === step ? "now" : "wait"}><b>{i + 1}</b>{t}</li>)}</ol>
          <div className="dph-bar" role="progressbar" aria-valuemin={0} aria-valuemax={100} aria-valuenow={step * 25}><i style={{ width: `${step * 25}%` }} /></div><p className="dph-rule" role="status">Please keep this window open. The picture you chose is never sent, only the smaller copy.</p></div>}
        {view === "error" && <div className="dph-in"><div className="dph-err" role="alert">{msg}</div>
          <div className="dph-list"><button type="button" className="dph-row" onClick={() => input.current?.click()}><Up />Choose another picture</button></div>
          <div className="dph-btns"><button type="button" className="dph-btn" onClick={reset}>Back</button><button type="button" className="dph-btn" onClick={close}>Close</button></div></div>}
      </div>
    </div>
  );
}
export const openPhotoDialog = (): void => { window.dispatchEvent(new CustomEvent(PHOTO_EVENT)); };

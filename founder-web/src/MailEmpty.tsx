// Founder empty folder (his 27 Dec 2026 10:18 word): the folder says it is empty, plainly, with the founder's own 3D crystal.
// The crystal: a slowly turning glass dodecahedron with glowing edges in the folder's colour, a lit core and a ring of light.
// Painter: Three.js WebGPURenderer (three/webgpu) first; on a browser without a WebGPU adapter the same renderer runs its WebGL2
// backend; without WebGL a still CSS crystal. Reduced motion paints one still frame. The loop stops when the crystal is off screen
// or the tab is hidden, and everything is disposed on unmount. Founder code only, never shared with the awam scene.
import { useEffect, useRef, useState } from "react";
import type * as TW from "three/webgpu";
import type { FolderKey } from "./mail_folders_pure";
import { emptyCopy, emptyTint, pickPainter, rgb01, ringPoints, type Painter } from "./mail_empty_pure";

function webgl2(): boolean { try { return !!document.createElement("canvas").getContext("webgl2"); } catch { return false; } }

export function MailEmpty({ k }: { k: FolderKey }) {
  const host = useRef<HTMLDivElement>(null);
  const [painter, setPainter] = useState<Painter | null>(null);
  const tint = emptyTint(k), words = emptyCopy(k);

  useEffect(() => {
    const el = host.current; if (!el) return;
    let dead = false, run = false, onScreen = true;
    let r: TW.WebGPURenderer | null = null; const trash: { dispose(): void }[] = [];
    const still = typeof matchMedia === "function" && matchMedia("(prefers-reduced-motion: reduce)").matches;
    const gpu = typeof navigator !== "undefined" && "gpu" in navigator;
    const p = pickPainter({ gpu, webgl2: webgl2() });
    if (p === "css") { setPainter("css"); return; }
    let io: IntersectionObserver | null = null; const vis = () => { tick(); };
    let tick = () => {};
    (async () => {
      try {
        const T = await import("three/webgpu"); if (dead) return;
        const size = Math.max(120, Math.min(220, el.clientWidth || 200));
        r = new T.WebGPURenderer({ antialias: true, alpha: true, powerPreference: "low-power", forceWebGL: p === "webgl" });
        r.setPixelRatio(Math.min(2, window.devicePixelRatio || 1)); r.setSize(size, size); await r.init(); if (dead) { r.dispose(); return; }
        const cv = r.domElement; cv.setAttribute("aria-hidden", "true"); cv.className = "mxe-cv"; el.appendChild(cv);
        const [cr, cg, cb] = rgb01(tint); const c = new T.Color(cr, cg, cb);
        const scene = new T.Scene(); const cam = new T.PerspectiveCamera(36, 1, 0.1, 50); cam.position.set(0, 0.35, 5.4); cam.lookAt(0, 0, 0);
        scene.add(new T.AmbientLight(0xffffff, 0.55)); const key = new T.DirectionalLight(0xffffff, 1.6); key.position.set(2.5, 3, 4); scene.add(key);
        const glow = new T.PointLight(c, 3.2, 8); glow.position.set(0, 0, 0); scene.add(glow);
        const g = new T.Group(); scene.add(g);
        const gem = new T.DodecahedronGeometry(1, 0); trash.push(gem);
        const glass = new T.MeshPhysicalMaterial({ color: c, metalness: 0.12, roughness: 0.08, clearcoat: 1, clearcoatRoughness: 0.06, iridescence: 0.85, iridescenceIOR: 1.35, transparent: true, opacity: 0.4, flatShading: true, depthWrite: false }); trash.push(glass);
        g.add(new T.Mesh(gem, glass));
        const eg = new T.EdgesGeometry(gem); trash.push(eg); const em = new T.LineBasicMaterial({ color: c, transparent: true, opacity: 0.95 }); trash.push(em);
        g.add(new T.LineSegments(eg, em));
        const coreG = new T.OctahedronGeometry(0.38, 0); trash.push(coreG); const coreM = new T.MeshStandardMaterial({ color: c, emissive: c, emissiveIntensity: 1.8, roughness: 0.3, metalness: 0.2 }); trash.push(coreM);
        const core = new T.Mesh(coreG, coreM); g.add(core);
        const ringG = new T.BufferGeometry(); ringG.setAttribute("position", new T.Float32BufferAttribute(ringPoints(72, 1.62, 0.42), 3)); trash.push(ringG);
        const ringM = new T.PointsMaterial({ color: c, size: 0.05, transparent: true, opacity: 0.85, depthWrite: false }); trash.push(ringM);
        const ring = new T.Points(ringG, ringM); scene.add(ring);
        g.rotation.set(0.35, 0.6, 0);
        const t0 = performance.now();
        const frame = () => {
          const t = (performance.now() - t0) / 1000;
          g.rotation.y = 0.6 + t * 0.28; g.position.y = Math.sin(t * 1.1) * 0.06;
          core.rotation.y = -t * 0.9; core.rotation.x = t * 0.5; ring.rotation.y = -t * 0.18;
          r!.render(scene, cam);
        };
        frame(); setPainter(p);
        if (still) return;
        tick = () => { const want = onScreen && !document.hidden && !dead; if (want && !run) { run = true; r!.setAnimationLoop(frame); } else if (!want && run) { run = false; r!.setAnimationLoop(null); } };
        io = new IntersectionObserver((e) => { onScreen = e.some((x) => x.isIntersecting); tick(); }); io.observe(el);
        document.addEventListener("visibilitychange", vis); tick();
      } catch { if (!dead) setPainter("css"); }
    })();
    return () => {
      dead = true; io?.disconnect(); document.removeEventListener("visibilitychange", vis);
      try { r?.setAnimationLoop(null); } catch { /* already stopped */ }
      for (const x of trash) { try { x.dispose(); } catch { /* gone */ } }
      try { r?.domElement.remove(); r?.dispose(); } catch { /* gone */ }
    };
  }, [tint]);

  return (
    <div className="mxe" role="status" aria-live="polite" style={{ ["--mxe" as string]: tint }}>
      <div ref={host} className="mxe-3d" data-gfx={painter ?? "loading"}>{painter === "css" && <span className="mxe-css" aria-hidden="true" />}</div>
      <h3 className="mxe-t">{words.title}</h3>
      <p className="mxe-l">{words.line}</p>
    </div>
  );
}

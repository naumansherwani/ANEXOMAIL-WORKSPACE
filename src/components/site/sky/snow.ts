// @ts-nocheck
/** Snow lies on the edges of the page. The cursor (or a finger) knocks it off: round balls of snow fall down, land on the next edge or break into powder. The bare edge shines wet
 * with a soft curved rim, and fifteen seconds after the last touch light flakes come down on it until it is full again (his 31 Dec 2026 05:45 word). */
export const REST_MS = 15000;
/** The sheet is drawn at the size it really has on the screen. A phone hides and shows its address bar: innerHeight is then smaller than the sheet, and a picture made for
 * innerHeight was stretched downwards, so the snow of the clock slid over its digits (his phone, 31 Dec 2026 19:45). */
export const sheetSize = (cv: { clientWidth: number; clientHeight: number }, w: number, h: number) => ({ W: cv.clientWidth || w, H: cv.clientHeight || h });
type Ledge = { ink: Float32Array | null; deep: number; el: Element; words: Element | null; max: number; wet: Float32Array; at: number; h: Float32Array; x: number; y: number; w: number; r: number };
type Ball = { x: number; y: number; vx: number; vy: number; r: number; a: number; s: number; life: number; from?: Ledge };
/** The upper line of what is really drawn in an element, one number for each of n columns in pixels from its top, -1 where nothing is drawn. Words are drawn once with their own
 * letters and places, the A of the logo with its own shape; the logo itself is never touched (his 31 Dec 2026 21:27 word: snow on the logo and on ANEXOMAIL WORKSPACE). */
export function inkTop(el: Element, n: number): Float32Array | null {
  const b = el.getBoundingClientRect(), S = 4, cv = document.createElement("canvas");
  cv.width = Math.ceil(b.width * S); cv.height = Math.ceil(b.height * S);
  const c = cv.getContext("2d", { willReadFrequently: true });
  if (!c || !cv.width || !cv.height) return null;
  c.scale(S, S);
  const shape = el.querySelector("path");
  if (shape) { const v = (el.getAttribute("viewBox") || "0 0 64 64").split(" ").map(Number); c.scale(b.width / v[2]!, b.height / v[3]!); c.fill(new Path2D(shape.getAttribute("d")!)); }
  else {
    const walk = document.createTreeWalker(el, NodeFilter.SHOW_TEXT), r = document.createRange();
    for (let t = walk.nextNode(); t; t = walk.nextNode()) {
      const st = getComputedStyle(t.parentElement!); c.font = `${st.fontWeight} ${st.fontSize} ${st.fontFamily}`;
      for (let i = 0; i < t.data.length; i++) {
        r.setStart(t, i); r.setEnd(t, i + 1);
        const q = r.getBoundingClientRect(), m = c.measureText(t.data[i]);
        c.fillText(t.data[i], q.left - b.left, q.top - b.top + (q.height - m.fontBoundingBoxAscent - m.fontBoundingBoxDescent) / 2 + m.fontBoundingBoxAscent);
      }
    }
  }
  const d = c.getImageData(0, 0, cv.width, cv.height).data, out = new Float32Array(n).fill(-1);
  for (let i = 0; i < n; i++) {
    const x = Math.min(cv.width - 1, Math.round((i / (n - 1)) * (cv.width - 1)));
    for (let y = 0; y < cv.height; y++) if (d[(y * cv.width + x) * 4 + 3]! > 110) { out[i] = y / S; break; }
  }
  // a word in capitals carries one soft layer along its top, from its first letter to its last upright one, so the word stays as easy to read as before
  if (el.getAttribute("data-ink") === "word") {
    const on = [...out].map((y, i) => [y, i]).filter(([y]) => y! >= 0), up = Math.min(...on.map(([y]) => y!)), high = on.filter(([y]) => y! < up + 1.3).map(([, i]) => i!);
    if (high.length) out.fill(-1).fill(up, Math.max(0, high[0]! - 2), Math.min(n, high[high.length - 1]! + 3));
  }
  return out;
}
export function startSnow(cv: HTMLCanvasElement, list: [Element, number][], still = false, top: () => number = () => 0, covered: () => boolean = () => false) {
  const c = cv.getContext("2d")!;
  let W = 0, H = 0, raf = 0, last = 0, px = -1, py = -1, pvx = 0;
  const N = 96, L: Ledge[] = list.map(([el, max]) => ({ el, max, ink: null, deep: 13, words: el.querySelector?.(".sk-time") ?? null, wet: new Float32Array(N), at: -REST_MS, h: new Float32Array(N), x: 0, y: 0, w: 0, r: 0 })), B: Ball[] = [], P: Ball[] = [], F: Ball[] = [];
  let nap = 0;
  const full = (l: Ledge, i: number) => {
    if (l.ink) {
      // on a letter or on the A of the logo the snow lies on what is flat and slides from what is steep
      const y = l.ink[i]!;
      if (y < 0) return 0;
      // the A of the logo: a light cap on its top, thinning out down both sides (his 21:32 word)
      if (l.el.tagName === "svg") {
        const x = (i / (N - 1) - 0.5) * l.w, dome = Math.min(...l.ink.filter((v) => v >= 0)) - 1.7 + x * x * 0.2;
        return Math.max(0, Math.min(l.max * Math.exp(-((x / (l.w * 0.15)) ** 2)), y - dome));
      }
      const a = l.ink[Math.max(0, i - 1)]!, b = l.ink[Math.min(N - 1, i + 1)]!, step = (l.w / N) * 2, slope = a < 0 || b < 0 ? 0.6 : Math.abs(a - b) / step;
      return (l.max * (0.8 + 0.13 * Math.sin(i * 0.23 + 1) + 0.09 * Math.sin(i * 0.61))) / (1 + slope * 0.75);
    }
    const t = i / (N - 1), e = Math.min(1, (Math.min(t, 1 - t) * l.w) / (l.r * 0.9 + 6)), n = Math.sin(t * 9.1 + l.max) * 0.16 + Math.sin(t * 23 + 2) * 0.09 + Math.sin(t * 51) * 0.05;
    return l.max * Math.sqrt(Math.max(0, e * (2 - e))) * (0.78 + n);
  };
  const measure = () => { for (const l of L) { const b = l.el.getBoundingClientRect(); l.x = b.left; l.y = b.top; l.w = b.width; l.r = Math.min(b.height / 2, 22); if (l.ink) l.deep = b.height * 0.8; } };
  const size = () => { const d = Math.min(devicePixelRatio || 1, 2); ({ W, H } = sheetSize(cv, innerWidth, innerHeight)); cv.width = W * d; cv.height = H * d; c.setTransform(d, 0, 0, d, 0, 0); measure(); };
  /* the top edge of a rounded box: lower at both ends */
  const edge = (l: Ledge, i: number) => { if (l.ink) return Math.max(0, l.ink[i]!); const x = (i / (N - 1)) * l.w, q = Math.min(x, l.w - x); return q < l.r ? l.r - Math.sqrt(Math.max(0, l.r * l.r - (l.r - q) ** 2)) : 0; };
  const knock = (x: number, y: number, vx: number, R: number) => {
    for (const l of L) {
      if (x < l.x - R || x > l.x + l.w + R || y < l.y - l.max - 16 || y > l.y + l.deep) continue;
      let vol = 0, mx = 0;
      const wide = R * 1.45; // a wide soft bell, so no step is left where the cursor passed
      for (let i = 0; i < N; i++) {
        const X = l.x + (i / (N - 1)) * l.w, d = Math.abs(X - x);
        if (d > wide) continue;
        const s = Math.cos((d / wide) * 1.5708) ** 2, t = l.h[i]! * s * 0.94;
        l.wet[i] = Math.max(l.wet[i]!, s);
        vol += (t * l.w) / N; mx += X * t; l.h[i]! -= t;
      }
      if (vol > 1) l.at = performance.now();
      if (vol < 14) continue;
      const cx = mx / ((vol * N) / l.w);
      for (let k = 0; vol > 10 && k < 7; k++) {
        const r = Math.min(6.4, 2.6 + Math.random() * 3.6), v = Math.PI * r * r * 0.62; vol -= v;
        B.push({ x: cx + (Math.random() - 0.5) * R * 1.3, y: l.y - 4 - Math.random() * 5, vx: vx * (0.18 + Math.random() * 0.2) + (Math.random() - 0.5) * 60, vy: -30 - Math.random() * 90, r, a: Math.random() * 6, s: (Math.random() - 0.5) * 9, life: 1, from: l });
      }
      puff(cx, l.y - 3, 8, vx);
    }
  };
  const puff = (x: number, y: number, n: number, vx = 0) => { for (let i = 0; i < n; i++) P.push({ x: x + (Math.random() - 0.5) * 14, y, vx: vx * 0.06 + (Math.random() - 0.5) * 90, vy: -Math.random() * 70, r: 0.6 + Math.random() * 1.5, a: 0, s: 0, life: 1 }); };
  const draw = () => {
    if (cv.clientHeight && cv.clientHeight !== H) return size(), draw();
    measure();
    c.clearRect(0, 0, W, H);
    const line = top(), cover = covered();
    for (const l of L) {
      const inBar = l.y < line;
      if (!inBar && cover) continue; // an open drop-down lies over the page, so the snow of the page stays under it
      if (l.y > H + 20 || l.y + 60 < 0 || !l.w) continue;
      c.save(); if (!inBar) { c.beginPath(); c.rect(0, line, W, H); c.clip(); }
      /* the snow never lies on the digits, whatever the page does: their place is cut out of the sheet */
      if (l.words) { const b = l.words.getBoundingClientRect(); c.beginPath(); c.rect(0, 0, W, H); c.rect(b.left - 2, b.top, b.width + 4, b.height); c.clip("evenodd"); }
      const tone = c.createLinearGradient(0, l.y - l.max, 0, l.y + 5); tone.addColorStop(0, "#ffffff"); tone.addColorStop(0.55, "#eaf2fd"); tone.addColorStop(1, "#a9c1e2");
      c.fillStyle = tone;
      if (l.ink) {
        // every letter carries its own little load; between two letters there is air
        const tiny = l.max < 2, lift = tiny ? 0.2 : 0.35;
        const white = c.createLinearGradient(0, l.y - l.max, 0, l.y + l.max); white.addColorStop(0, "#ffffff"); white.addColorStop(1, "#dce8f9"); c.fillStyle = white;
        for (let i = 0; i < N; i++) {
          if (l.ink[i]! < 0) continue;
          let j = i; while (j + 1 < N && l.ink[j + 1]! >= 0 && Math.abs(l.ink[j + 1]! - l.ink[j]!) < l.w * 0.06 + 1.5) j++;
          if (j > i) {
            c.beginPath();
            for (let k = i; k <= j; k++) c.lineTo(l.x + (k / (N - 1)) * l.w, l.y + l.ink[k]! - l.h[k]! * Math.min(1, 0.45 + (Math.min(k - i, j - k) * l.w) / N / 2));
            for (let k = j; k >= i; k--) c.lineTo(l.x + (k / (N - 1)) * l.w, l.y + l.ink[k]! + (l.h[k]! > 0.3 ? lift : 0));
            c.closePath(); c.fill();
            // a thin cool shade under the snow keeps white snow and white letters apart
            if (!tiny) { c.strokeStyle = "rgba(20,40,84,.75)"; c.lineWidth = 0.7; c.beginPath();
            for (let k = i; k <= j; k++) { const Y = l.y + l.ink[k]! + lift + 0.35; if (l.h[k]! > 0.5) c.lineTo(l.x + (k / (N - 1)) * l.w, Y); else c.moveTo(l.x + (k / (N - 1)) * l.w, Y); }
            c.stroke(); }
          }
          i = j;
        }
        c.restore(); continue;
      }
      c.beginPath(); c.moveTo(l.x + 2, l.y + edge(l, 0) + 1);
      for (let i = 0; i < N; i++) c.lineTo(l.x + (i / (N - 1)) * l.w, l.y + edge(l, i) - l.h[i]!);
      for (let i = N - 1; i >= 0; i--) c.lineTo(l.x + (i / (N - 1)) * l.w, l.y + edge(l, i) + Math.min(1.8, l.h[i]! * (0.2 + 0.16 * Math.sin(i * 0.63))));
      c.closePath(); c.fill();
      c.strokeStyle = "rgba(255,255,255,.9)"; c.lineWidth = 0.8; c.beginPath();
      for (let i = 1; i < N - 1; i++) { const X = l.x + (i / (N - 1)) * l.w, Y = l.y + edge(l, i) - l.h[i]!; if (l.h[i]! > 0.8) c.lineTo(X, Y); else c.moveTo(X, Y); }
      c.stroke();
      /* the bare edge is wet glass: a cool film with one bright line, strongest where the snow is gone, fading as it dries */
      for (let i = 1; i < N; i++) {
        const a = l.wet[i]! * (1 - Math.min(1, l.h[i]! / (l.max * 0.6)));
        if (a < 0.02) continue;
        const X0 = l.x + ((i - 1) / (N - 1)) * l.w, X1 = l.x + (i / (N - 1)) * l.w, Y0 = l.y + edge(l, i - 1), Y1 = l.y + edge(l, i);
        c.lineCap = "butt"; c.lineWidth = 2.6; c.strokeStyle = `rgba(150,196,245,${(a * 0.42).toFixed(3)})`; c.beginPath(); c.moveTo(X0, Y0 + 1.2); c.lineTo(X1, Y1 + 1.2); c.stroke();
        c.lineWidth = 0.9; c.strokeStyle = `rgba(255,255,255,${(a * (0.62 + 0.3 * Math.sin(i * 0.5))).toFixed(3)})`; c.beginPath(); c.moveTo(X0, Y0 + 0.4); c.lineTo(X1, Y1 + 0.4); c.stroke();
      }
      c.restore();
    }
    /* falling snow passes behind the clock: its digits are never covered */
    c.save(); c.beginPath(); c.rect(0, 0, W, H); for (const l of L) if (l.y < line) { const b = l.el.getBoundingClientRect(); c.rect(b.left, b.top + 1, b.width, b.height); } c.clip("evenodd");
    for (const b of B) {
      c.save(); c.translate(b.x, b.y);
      const g = c.createRadialGradient(-b.r * 0.35, -b.r * 0.4, b.r * 0.1, 0, 0, b.r); g.addColorStop(0, "#fff"); g.addColorStop(0.6, "#e6effb"); g.addColorStop(1, "#8fabd2");
      c.fillStyle = g; c.rotate(b.a); c.beginPath();
      for (let k = 0; k < 10; k++) { const t = (k / 10) * 6.283, r = b.r * (1 + 0.07 * Math.sin(k * 2.4 + b.s)); k ? c.lineTo(Math.cos(t) * r, Math.sin(t) * r) : c.moveTo(r, 0); }
      c.closePath(); c.fill(); c.restore();
    }
    c.fillStyle = "#f4f9ff";
    for (const p of P) { c.globalAlpha = Math.max(0, p.life) * 0.85; c.beginPath(); c.arc(p.x, p.y, p.r, 0, 6.3); c.fill(); }
    c.globalAlpha = 0.92; for (const f of F) { c.beginPath(); c.arc(f.x, f.y, f.r, 0, 6.3); c.fill(); }
    c.globalAlpha = 1; c.restore();
  };
  const loop = (t: number) => {
    const dt = Math.min(0.04, (t - last) / 1000 || 0.016); last = t; let grow = false;
    let rest = 0;
    for (const l of L) {
      const due = l.at + REST_MS - t, snowing = due <= 0;
      let low = 0, damp = false;
      for (let i = 0; i < N; i++) {
        const f = full(l, i), a = l.h[Math.max(0, i - 1)]!, b = l.h[Math.min(N - 1, i + 1)]!, gap = f - l.h[i]!;
        if (gap > 0.05 && snowing) l.h[i] = Math.min(f, l.h[i]! + dt * l.max * 0.11);
        if (gap > 0.05) low += gap;
        if (!l.ink && (snowing || Math.abs(a + b - 2 * l.h[i]!) > 0.05)) l.h[i]! += ((a + b) / 2 - l.h[i]!) * 0.02;
        if (l.wet[i]! > 0) { l.wet[i] = Math.max(0, l.wet[i]! - dt * (snowing ? 0.35 : 0.055)); damp = true; }
      }
      if (damp) grow = true;
      if (low < 0.5) continue;
      if (!snowing) { rest = rest ? Math.min(rest, due) : due; continue; }
      grow = true;
      /* the flakes come down only where snow is missing */
      if (F.length < 40 && Math.random() < dt * 16 && l.y > -20 && l.y < H) {
        const i = Math.floor(Math.random() * N);
        if (full(l, i) - l.h[i]! > l.max * 0.12) F.push({ x: l.x + (i / (N - 1)) * l.w, y: Math.max(-4, l.y - 46 - Math.random() * 40), vx: (Math.random() - 0.5) * 9, vy: 26 + Math.random() * 16, r: 0.8 + Math.random() * 1.1, a: Math.random() * 6, s: l.y, life: 1 });
      }
    }
    for (let i = F.length - 1; i >= 0; i--) { const f = F[i]!; f.a += dt * 2.4; f.x += (f.vx + Math.sin(f.a) * 8) * dt; f.y += f.vy * dt; if (f.y > f.s - 2) F.splice(i, 1); }
    for (let i = B.length - 1; i >= 0; i--) {
      const b = B[i]!, y0 = b.y; b.vy += 620 * dt; b.vx *= 0.995; b.x += b.vx * dt; b.y += b.vy * dt; b.a += b.s * dt;
      if (Math.random() < 0.12) P.push({ x: b.x, y: b.y, vx: b.vx * 0.2, vy: b.vy * 0.25, r: 0.7, a: 0, s: 0, life: 0.6 });
      let end = b.y > H + 20;
      if (!end && b.vy > 0) for (const l of L) if (l !== b.from && b.x > l.x && b.x < l.x + l.w && y0 + b.r <= l.y && b.y + b.r > l.y) {
        const k = ((b.x - l.x) / l.w) * (N - 1), q = (b.r / l.w) * N * 1.6;
        for (let j = 0; j < N; j++) l.h[j]! = Math.min(l.max * (l.y < top() ? 1.05 : 1.4), l.h[j]! + b.r * 0.55 * Math.exp(-(((j - k) / q) ** 2)));
        puff(b.x, l.y - 3, 7); end = true; break;
      }
      if (end) B.splice(i, 1);
    }
    for (let i = P.length - 1; i >= 0; i--) { const p = P[i]!; p.vy += 190 * dt; p.x += p.vx * dt; p.y += p.vy * dt; p.life -= dt * 1.3; if (p.life <= 0) P.splice(i, 1); }
    draw(); raf = B.length || P.length || F.length || grow ? requestAnimationFrame(loop) : 0;
    /* nothing moves until the snow is due again: the page sleeps, one timer wakes it */
    clearTimeout(nap); if (!raf && rest) nap = window.setTimeout(wake, rest + 30);
  };
  const wake = () => { if (!raf && !still) { last = performance.now(); raf = requestAnimationFrame(loop); } };
  const move = (e: PointerEvent) => { if (px >= 0) pvx = (e.clientX - px) * 22; if (px < 0 || Math.hypot(e.clientX - px, e.clientY - py) > 2) { knock(e.clientX, e.clientY, Math.max(-420, Math.min(420, pvx)), 15); px = e.clientX; py = e.clientY; wake(); } };
  const onScroll = () => { measure(); if (!raf) draw(); }, onSize = () => { size(); draw(); };
  /* the letters are read again when the font of the page has arrived */
  const read = () => { for (const l of L) if (l.el.hasAttribute?.("data-ink")) { l.ink = inkTop(l.el, N); for (let i = 0; i < N; i++) l.h[i] = full(l, i); } measure(); };
  size(); read(); for (const l of L) for (let i = 0; i < N; i++) l.h[i] = full(l, i); draw();
  let gone = false; if (L.some((l) => l.ink)) void document.fonts?.ready.then(() => { if (!gone && L.some((l) => l.ink)) { read(); draw(); } });
  if (!still) { addEventListener("pointermove", move, { passive: true }); addEventListener("pointerdown", move, { passive: true }); }
  addEventListener("scroll", onScroll, { passive: true }); addEventListener("resize", onSize);
  /* a bar that comes or goes above the header moves the clock without a scroll or a resize of the window */
  const seen = typeof ResizeObserver === "undefined" ? null : new ResizeObserver(onScroll);
  seen?.observe(document.body); for (const l of L) seen?.observe(l.el); const head = list[0]?.[0].closest?.("header"); if (head?.previousElementSibling) seen?.observe(head.previousElementSibling);
  return { measure: onScroll, stop() { gone = true; seen?.disconnect(); cancelAnimationFrame(raf); clearTimeout(nap); removeEventListener("pointermove", move); removeEventListener("pointerdown", move); removeEventListener("scroll", onScroll); removeEventListener("resize", onSize); } };
}

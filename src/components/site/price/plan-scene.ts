// @ts-nocheck
/** The picture on a price card (approved V3): every lit window is one person of the package. 5, 20, 60, 570 and 7,000 are really drawn, one by one; Max is the night side of the earth. */
const TONE = {
  basic: ["#6366F1", "#2A2C6B", "#3F42A8", "#1C1E4A", "#E0E7FF", "#8C93D8"],
  pro: ["#3E7BFA", "#123A8C", "#2558C4", "#0D2B66", "#E6EEFF", "#8FB8FF"],
  business: ["#4a76c4", "#1B3666", "#35578F", "#13284C", "#FFE3BF", "#FFAA46"],
  business_pro: ["#5C95F2", "#2360D0", "#8DB8FA", "#1B4FAE", "#FFFFFF", "#F08A3E"],
  business_premium: ["#CF7A45", "#5E2F19", "#9A5630", "#3B1E11", "#F9DEC9", "#CF7A45"],
  business_max: ["#2F6FD0", "#12305F", "#1E4E9E", "#0B2146", "#F5F8FB", "#9CCBFF"],
};
// THE SCENE: every lit window is one person. 5, 20, 60, 570 and 7,000 are really drawn, one by one; Max is the night side of the earth, with no count.
const LAMP = "#FFD9A0";
export function drawPlanScene(cv, id) {
  // the scene is composed 176 high and drawn to the height of the card
  const z = cv.clientHeight / 176,
    W = cv.clientWidth / (z || 1),
    H = 176,
    d = Math.min(devicePixelRatio || 1, 2),
    x = cv.getContext("2d");
  if (!W || !x) return;
  cv.width = W * z * d;
  cv.height = H * z * d;
  x.setTransform(d * z, 0, 0, d * z, 0, 0);
  let s = 7 + id.length * 31;
  const r = () => ((s = Math.imul(s ^ (s >>> 15), 1 | s)), (s ^= s + Math.imul(s ^ (s >>> 7), 61 | s)), ((s ^ (s >>> 14)) >>> 0) / 4294967296);
  const col = TONE[id];
  let lit = 0;
  const glow = (cx, cy, R, c, a) => {
    const g = x.createRadialGradient(cx, cy, 0, cx, cy, R);
    g.addColorStop(0, c);
    g.addColorStop(1, "transparent");
    x.globalAlpha = a;
    x.fillStyle = g;
    x.fillRect(0, 0, W, H);
    x.globalAlpha = 1;
  };
  if (id !== "business_pro")
    for (let i = 0; i < 46; i++) {
      x.globalAlpha = 0.15 + r() * 0.5;
      x.fillStyle = "#fff";
      x.fillRect(r() * W, r() * H * 0.5, 1, 1);
    }
  x.globalAlpha = 1;
  if (id !== "business_pro") glow(W * 0.5, H * 0.98, W * 0.62, col[0], id === "basic" ? 0.34 : 0.42);
  const hill = (y, a, c) => {
    x.fillStyle = c;
    x.beginPath();
    x.moveTo(0, H);
    for (let i = 0; i <= W; i += 6) x.lineTo(i, y + Math.sin((i / W) * 5 + a) * 7 + Math.sin((i / W) * 13 + a * 3) * 3);
    x.lineTo(W, H);
    x.fill();
  };
  const win = (a, b, w, h, c = LAMP) => {
    x.fillStyle = c;
    x.fillRect(a, b, w, h);
    lit++;
  };
  const block = (a, b, w, h, c1, c2) => {
    const g = x.createLinearGradient(0, b, 0, b + h);
    g.addColorStop(0, c1);
    g.addColorStop(1, c2);
    x.fillStyle = g;
    x.fillRect(a, b, w, h);
  };
  const G = H - 18;
  if (id === "basic") {
    hill(H * 0.66, 1, "#171A2B");
    hill(H * 0.8, 3, "#11131F");
    glow(W / 2, G - 26, 95, LAMP, 0.3);
    const w = 108,
      a = W / 2 - w / 2,
      b = G - 46;
    block(a, b, w, 46, "#2B2E4E", "#191B30");
    x.fillStyle = "#3A3E6B";
    x.beginPath();
    x.moveTo(a - 9, b);
    x.lineTo(W / 2, b - 34);
    x.lineTo(a + w + 9, b);
    x.fill();
    x.fillStyle = "#2B2E4E";
    x.fillRect(a + w - 30, b - 32, 10, 20);
    win(W / 2 - 6, b - 19, 12, 11);
    for (const k of [10, 33, 64, 87]) win(a + k, b + 12, 12, 16);
    x.fillStyle = "#0E1014";
    x.fillRect(a + w / 2 - 6, b + 20, 12, 26);
    x.fillStyle = "#0B0D15";
    x.fillRect(0, G, W, H);
  }
  if (id === "pro") {
    hill(H * 0.62, 2, "#0C1C42");
    hill(H * 0.76, 4, "#091634");
    const w = Math.min(76, (W - 50) / 4);
    for (let i = 0; i < 4; i++) {
      const a = W / 2 + (i - 2) * (w + 8) + 4,
        h = 52 + [8, 20, 0, 14][i],
        b = G - h;
      glow(a + w / 2, G - 20, 60, LAMP, 0.12);
      block(a, b, w, h, "#1D3F82", "#0E2350");
      x.fillStyle = "#2A57AE";
      if (i % 2) {
        x.beginPath();
        x.moveTo(a - 4, b);
        x.lineTo(a + w / 2, b - 18);
        x.lineTo(a + w + 4, b);
        x.fill();
      } else x.fillRect(a - 3, b - 4, w + 6, 5);
      const u = (w - 24) / 2;
      for (let k = 0; k < 3; k++) win(a + 7 + k * u, b + 9, 8, 11);
      win(a + 7, b + 30, 8, 11);
      win(a + 7 + 2 * u, b + 30, 8, 11);
    }
    x.fillStyle = "#050A18";
    x.fillRect(0, G, W, H);
  }
  if (id === "business") {
    for (let i = 0; i < 11; i++) {
      const w = 22 + r() * 26,
        h = 30 + r() * 62;
      block((i * W) / 10 - 14, G - h, w, h, "#122B54", "#0B1C3A");
    }
    glow(W / 2, G - 70, 120, "#FFAA46", 0.24);
    const w = 88,
      h = 134,
      a = W / 2 - w / 2,
      b = G - h;
    block(a, b, w, h, "#2C5490", "#12294C");
    x.fillStyle = "#4a76c4";
    x.fillRect(a, b, 1.5, h);
    x.fillStyle = "#FFAA46";
    x.fillRect(W / 2 - 0.7, b - 15, 1.4, 15);
    for (let j = 0; j < 10; j++) for (let k = 0; k < 6; k++) win(a + 8 + k * 12.6, b + 8 + j * 12, 8, 7);
    x.fillStyle = "#050A16";
    x.fillRect(0, G, W, H);
  }
  if (id === "business_pro") {
    const T = [];
    let c = 0;
    const m = 15,
      tw = W / m;
    for (let i = 0; i < m; i++) {
      const near = 1 - Math.abs(i - 7) / 8,
        rows = Math.round(7 + near * 13 + r() * 6);
      T.push([i * tw + 2, tw - 4, rows]);
      c += rows * 3;
    }
    {
      const k = x.createLinearGradient(0, 0, 0, H);
      k.addColorStop(0, "#CFE4FA");
      k.addColorStop(0.6, "#EEF6FE");
      k.addColorStop(1, "#FFE3C6");
      x.fillStyle = k;
      x.fillRect(0, 0, W, H);
    }
    {
      const q = (R, c) => {
        const k = x.createRadialGradient(W * 0.82, H * 0.2, 0, W * 0.82, H * 0.2, R);
        k.addColorStop(0, `rgba(${c},.85)`);
        k.addColorStop(1, `rgba(${c},0)`);
        x.fillStyle = k;
        x.fillRect(0, 0, W, H);
      };
      q(W * 0.36, "255,190,120");
      q(24, "255,255,255");
    }
    const slots = [];
    for (const [a, w, rows] of T) {
      const h = rows * 6 + 7,
        b = G - h;
      block(a, b, w, h, "#FFFFFF", "#D5E5F6");
      const st = (w - 5) / 3;
      for (let j = 0; j < rows; j++) for (let k = 0; k < 3; k++) slots.push([a + 3.4 + k * st, b + 5 + j * 6, Math.max(2, st - 2)]);
    }
    for (let i = slots.length; i-- > 1;) {
      const j = Math.floor(r() * (i + 1));
      [slots[i], slots[j]] = [slots[j], slots[i]];
    }
    const hue = ["#7FB2EA", "#5C95F2", "#8DB8FA", "#FFB67A", "#F08A3E"];
    for (const q of slots.slice(0, 570)) win(q[0], q[1], q[2], 3, hue[Math.floor((q[0] / W) * 5 * 0.999)]);
    x.fillStyle = "#F7FBFF";
    x.fillRect(0, G, W, H);
  }
  if (id === "business_premium") {
    const hz = H * 0.36;
    const g = x.createLinearGradient(0, hz, 0, H);
    g.addColorStop(0, "#3A2114");
    g.addColorStop(1, "#0F0B09");
    x.fillStyle = g;
    x.fillRect(0, hz, W, H);
    glow(W / 2, hz, W * 0.55, "#CF7A45", 0.5);
    const P = (u, v) => {
      const y = hz + Math.pow(v, 1.7) * (H - hz) + 1,
        k = 0.35 + v * 1.5;
      return [W / 2 + (u - 0.5) * W * k * 1.5, y];
    };
    while (lit < 7000) {
      const v = r(),
        main = r();
      let u = r();
      if (main < 0.62) u = Math.round(u * 26) / 26 + (r() - 0.5) * 0.004;
      const vv = main >= 0.62 ? Math.round(v * 24) / 24 + (r() - 0.5) * 0.004 : v;
      const [a, b] = P(u, Math.max(0, vv));
      if (a < 0 || a > W - 1 || b > H - 1) continue;
      x.globalAlpha = 0.25 + r() * 0.75;
      win(a, b, b > H * 0.72 ? 1.3 : 0.9, b > H * 0.72 ? 1.3 : 0.9, r() < 0.2 ? "#FFF1E2" : "#F2B385");
    }
    x.globalAlpha = 1;
  }
  if (id === "business_max") {
    const R = W * 1.25,
      cx = W / 2,
      cy = H * 0.42 + R;
    glow(cx, H * 0.42, W * 0.6, "#5FA8FF", 0.42);
    x.save();
    x.beginPath();
    x.arc(cx, cy, R, 0, 7);
    x.clip();
    const g = x.createLinearGradient(0, H * 0.4, 0, H);
    g.addColorStop(0, "#0F3E86");
    g.addColorStop(0.25, "#0A2352");
    g.addColorStop(1, "#050C1E");
    x.fillStyle = g;
    x.fillRect(0, 0, W, H);
    for (let c = 0; c < 44; c++) {
      const a = r() * W,
        b = H * 0.46 + Math.pow(r(), 0.8) * H * 0.55,
        sp = 6 + r() * 24;
      glow(a, b, sp * 1.3, "#FFC27A", 0.12);
      for (let i = 0; i < 70; i++) {
        const t = r() * 6.3,
          q = sp * Math.pow(r(), 1.8);
        x.globalAlpha = 0.3 + r() * 0.7;
        x.fillStyle = r() < 0.3 ? "#FFFFFF" : "#FFD9A0";
        x.fillRect(a + Math.cos(t) * q * 1.7, b + Math.sin(t) * q * 0.55, 1.1, 1.1);
      }
    }
    x.globalAlpha = 1;
    x.restore();
    x.strokeStyle = "#CBE4FF";
    x.lineWidth = 1.4;
    x.shadowColor = "#5FA8FF";
    x.shadowBlur = 16;
    x.beginPath();
    x.arc(cx, cy, R, -Math.PI * 0.75, -Math.PI * 0.25);
    x.stroke();
    x.shadowBlur = 0;
    lit = -1;
  }
  cv.dataset.lit = String(lit);
  const f = x.createLinearGradient(0, H - 34, 0, H);
  f.addColorStop(0, "transparent");
  f.addColorStop(1, "#000");
  x.globalCompositeOperation = "destination-out";
  x.fillStyle = f;
  x.fillRect(0, H - 34, W, 34);
  x.globalCompositeOperation = "source-over";
}
export const PLAN_SCENE_WORDS = {
  basic: "A house with 5 lit windows, one for each person",
  pro: "A street with 20 lit windows, one for each person",
  business: "A tower with 60 lit windows, one for each person",
  business_pro: "A district with 570 lit windows, one for each person",
  business_premium: "A city with 7,000 lights, one for each person",
  business_max: "The earth at night, lights without a limit",
};

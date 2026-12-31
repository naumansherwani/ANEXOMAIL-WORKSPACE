// @ts-nocheck
/**
 * THE LIVING WORLD behind the public pages (his 31 Dec 2026 03:25 word: "Anexomail landing V4 ALL APPROVED").
 * A port of the approved demo V4: one 3D world drawn as pictures with depth, four lights of the day, three cameras,
 * messages as lines of light, the road with the owners' cars and their trucks, and the New Year out of the top of the A.
 * It only draws. It reads no account, sends nothing and changes no word of the page.
 * RULES OF THE A (his 02:07 word, gate SHAPE OF THE A): one joined line round the A, a closed tip, no word or ring over the A.
 */
import { FRAME, placeAt } from "./place";
import { ROAD_SPRITES } from "./road-sprites";
import { WEATHERS, WEATHER_TINT, weatherAmount, weatherOfWeek } from "./weather";
import { DEPTH, PICTURES, RAIL, ROAD } from "./world-pictures";

export type Stop = [
  selector: string,
  camera: "W" | "C" | "M",
  light: "own" | "morn" | "noon" | "eve" | "night",
  dark: number,
  near: number,
  lines: number,
  side: "l",
  rings?: "g",
];
type Wx = "clear" | "cloud" | "mist" | "rain" | "storm" | "snow";
/** What the visitor chose in the clock: "auto" follows the hour of the visitor and the live weather of his city; without it, the round of the weather. */
export type Sky = { light: "auto" | "morn" | "noon" | "eve" | "night"; weather: "auto" | Wx; train?: "red" | "blue" | "none"; live?: Wx; fall?: "auto" | "on" | "off" };
export type World = { sky(v: Sky): void; stop(): void; year(on: boolean, words?: string): void; refuse(on: boolean): void };
export type WorldOptions = {
  root: HTMLElement;
  gl: HTMLCanvasElement;
  fx: HTMLCanvasElement;
  stops: Stop[];
  still: boolean;
  quality: number;
  year: boolean;
  sky?: Sky;
  onReady?: () => void;
};

/** How long one light takes to become another, in seconds. */
export const FADE_S = 0.9;

/** The light of the visitor's own hour. */
export function lightOfHour(h: number): "night" | "morn" | "noon" | "eve" {
  return h < 5.3 || h >= 19.3 ? "night" : h < 9.5 ? "morn" : h < 16.3 ? "noon" : "eve";
}

export function startWorld({ root, gl: cv, fx, stops, still, quality, year, onReady, sky: firstSky }: WorldOptions): World | null {
  const g = cv.getContext("webgl", { antialias: false, alpha: false, powerPreference: "high-performance" }),
    c = fx.getContext("2d");
  if (!g || !c) return null;
  let RM = still,
    shown = false,
    dead = false,
    raf = 0,
    nyWant = year,
    nyWords = "";
  const ST = stops.map((s) => [...s]),
    mix = (a, b, t) => a + (b - a) * t,
    cl = (v, a = 0, b = 1) => Math.min(b, Math.max(a, v)),
    sm = (t) => t * t * (3 - 2 * t);
  const head = root.querySelector("header"),
    headerBottom = () => (head ? head.getBoundingClientRect().bottom : 0);
  let sky: Sky = firstSky ?? { light: "auto", weather: "auto" },
    wf = -1,
    sw = 0,
    linger = false,
    hush = 0,
    damp = 0,
    bolt = 0,
    grey = 0,
    kNow = -1;
  const own = () => {
    const d = new Date();
    return lightOfHour(d.getHours() + d.getMinutes() / 60);
  };
  const CAM = {
    M: { p: [258.9, 728.5, 24], a: [122, 1128, 24], l: 17, sy: 0.16, hor: 0.66, ax: 0.66, m: 0.66 },
    W: { p: [-190, 130, 22], a: [30, 1400, 205], l: 22.963, sy: 0.072, hor: 0.785, ax: 0.648, m: 0.648 },
    C: { p: [96, 800, 9], a: [158, 1128, 96], l: 21, hor: 0.8, ax: 0.66, m: 0.66 },
    H: { p: [150, 955, 16], a: [190, 1128, 118], l: 24, hor: 0.9, ax: 0.6, m: 0.62 },
  };
  for (const k in CAM) {
    const c = CAM[k],
      s = (a, b) => a.map((v, i) => v - b[i]),
      n = (v) => {
        const l = Math.hypot(...v);
        return v.map((x) => x / l);
      },
      x = (a, b) => [a[1] * b[2] - a[2] * b[1], a[2] * b[0] - a[0] * b[2], a[0] * b[1] - a[1] * b[0]];
    c.as = FRAME[k].as;
    c.f = n(s(c.a, c.p));
    c.r = n(x(c.f, [0, 0, 1]));
    c.u = x(c.r, c.f);
  }
  const dot = (a, b) => a[0] * b[0] + a[1] * b[1] + a[2] * b[2],
    proj = (c, q) => {
      const d = [q[0] - c.p[0], q[1] - c.p[1], q[2] - c.p[2]],
        z = dot(d, c.f);
      if (z < 8) return null;
      const D = Math.hypot(...d);
      return [0.5 + ((dot(d, c.r) / z) * c.l) / 36, 0.5 + (c.sy || 0) - ((dot(d, c.u) / z) * c.l * c.as) / 36, Math.pow(cl(220 / D), 0.55)];
    };
  const VS = "attribute vec2 a;void main(){gl_Position=vec4(a,0.,1.);}";
  const FS = `precision highp float;uniform sampler2D A,B,DA,DB;uniform vec2 R,P;uniform float T,M,zA,zB,horA,horB,dA,dB,sA,sB,al,nA,nB;uniform vec4 fA,fB;uniform vec3 cA,cB;uniform float F,K,N,V;
float h(vec2 p){p=fract(p*vec2(123.34,456.21));p+=dot(p,p+45.32);return fract(p.x*p.y);}
float n(vec2 p){vec2 i=floor(p),f=fract(p);f=f*f*(3.-2.*f);return mix(mix(h(i),h(i+vec2(1,0)),f.x),mix(h(i+vec2(0,1)),h(i+vec2(1,1)),f.x),f.y);}
float fb(vec2 p){float a=.5,s=0.;for(int i=0;i<4;i++){s+=a*n(p);p=p*2.03+7.1;a*=.5;}return s;}
float dm(sampler2D D,vec2 q){vec2 e=vec2(.0028,.005);float d=texture2D(D,clamp(q,.001,.999)).r;d=max(d,texture2D(D,clamp(q+vec2(e.x,0.),.001,.999)).r);d=max(d,texture2D(D,clamp(q-vec2(e.x,0.),.001,.999)).r);d=max(d,texture2D(D,clamp(q+vec2(0.,e.y),.001,.999)).r);return max(d,texture2D(D,clamp(q-vec2(0.,e.y),.001,.999)).r);}
/* the weather of the week: only in the distance, behind the tower; sz keeps it off the words */
vec3 wea(vec3 c,vec2 s,vec3 m,float hor,float nt,vec3 tc,float sz){
 float far=1.-smoothstep(.355,.415,m.r),up=hor-s.y,q=F*mix(.35,1.,sz);
 if(K<.5){float b=smoothstep(-.02,.025,up)*(1.-smoothstep(.06,.27,up));float d=fb(vec2(s.x*3.6-T*.040,s.y*11.+T*.010));float d2=fb(vec2(s.x*7.-T*.065,s.y*18.));d=smoothstep(.28,.74,d*.72+d2*.34);return mix(c,tc,d*b*q*mix(.78,.60,nt)*mix(.13,1.,far));}
 if(K<1.5){float b=smoothstep(.14,.27,up)*(1.-smoothstep(.40,.58,up));float d=fb(vec2(s.x*2.6-T*.030,s.y*8.-T*.004));d=smoothstep(.36,.66,d);return mix(c,tc,d*b*q*.66*far);}
 float ray=fb(vec2((s.x+up*.75)*7.-T*.035,1.3));ray=smoothstep(.40,.68,ray)*smoothstep(-.02,.10,up)*(1.-smoothstep(.45,.70,up)*.6);
 return c+mix(tc,vec3(.45,.58,.92),nt)*ray*q*far*mix(.24,.13,nt);
}
/* slow snow, only at night and on New Year's Day */
float sno(vec2 s){float v=0.;for(int i=0;i<3;i++){float k=float(i);vec2 p=vec2(s.x*(64.+k*40.)+sin(T*.30+k*2.+s.y*5.)*.7,s.y*(36.+k*22.)-T*(1.5-k*.3));vec2 q=floor(p),o=fract(p)-.5;float r=h(q+k*17.);o+=vec2(fract(r*7.)-.5,fract(r*13.)-.5)*.55;float z=.08+.10*fract(r*31.);v+=step(.84,r)*(1.-smoothstep(z*.25,z,length(o)))*(.8-k*.2);}return v;}
vec3 pic(sampler2D I,sampler2D D,vec4 f,float z,float hor,float dk,float side,float nt,vec3 tc){
 vec2 px=vec2(gl_FragCoord.x,R.y-gl_FragCoord.y);vec2 q=(px-f.xy)/f.zw;/* 0..1 in the picture */
 vec2 foc=vec2(.62,hor-.06);vec2 s=q;float d=dm(D,q);
 for(int i=0;i<3;i++){s=foc+(q-foc)/(1.+z*(.55+.30*d))+P*vec2(.019,.009)*(d-.30);d=dm(D,s);}
 vec3 m=texture2D(D,clamp(s,.001,.999)).rgb;float w=step(.5,m.g),below=max(0.,s.y-hor);
 float k=1./(below*9.+.05);vec2 wp=vec2((s.x-.5)*k*5.,k*7.);
 float rp=(n(wp*vec2(1.6,2.2)+vec2(T*.35,T*.8))-.5)+.6*(n(wp*vec2(4.,5.)-vec2(T*.5,-T*1.3))-.5);
 vec2 o=w*rp*vec2(.0024,.0055)*(.25+below*6.);vec3 c=texture2D(I,clamp(s+o,.001,.999)).rgb;
 float win=smoothstep(.25,.4,m.b)*(1.-smoothstep(.6,.8,m.b));float L=dot(c,vec3(.3,.6,.1));
 float cell=h(floor(s*vec2(230.,150.)));c*=1.+win*nt*(.07*sin(T*(.3+cell*.9)+cell*40.)-.05);
 float sky=smoothstep(.85,1.,m.b);vec3 _l=vec3(.3,.6,.1);float _n=min(dot(texture2D(I,clamp(s+vec2(.005,0.),.001,.999)).rgb,_l),dot(texture2D(I,clamp(s-vec2(.005,0.),.001,.999)).rgb,_l));c+=c*sky*step(.99,nt)*step(.42,L)*step(.22,L-max(_n,0.))*step(_n,.34)*.5*sin(T*2.+cell*60.);
 /* breath of mist over the lake, always behind the tower */
 float band=exp(-pow((s.y-hor+.028)/.034,2.));float mi=fb(vec2(s.x*4.-T*.018,s.y*22.+T*.01));mi=smoothstep(.36,.78,mi)*band*(1.-smoothstep(.40,.47,m.r));
 vec3 mc=mix(vec3(.80,.78,.80),vec3(.22,.29,.46),nt);c=mix(c,mc,mi*.42);
 vec2 e=px/R;float sz=R.x<R.y*.95?1.-smoothstep(.30,.46,e.y):smoothstep(.24,.60,e.x);
 if(F>.002)c=wea(c,s,m,hor,nt,tc,sz);
 float sn=max(step(.9,nt),N)*V;if(sn>.01)c=mix(c,mix(vec3(1.),vec3(.76,.83,.96),nt),sno(s)*mix(.85,.6,nt)*sz*sn);
 /* the edges of the tower breathe once in six seconds, in the evening and at night */
 c*=1.+smoothstep(.3,.55,nt)*smoothstep(.40,.43,m.r)*(1.-smoothstep(.50,.56,m.r))*(1.-win)*(1.-w)*smoothstep(.38,.75,L)*(.14*sin(T*1.0472)+.05);
 c=mix(c,vec3(1.,.16,.10)*L*1.5,al*win);
 float sc=0.;if(side<.5)sc=mix(.66+.20*(1.-nt),0.,smoothstep(.12,.64,e.x));else if(side<1.5)sc=.0;else if(side<2.5)sc=.70*smoothstep(.35,.95,e.y);else sc=.45*(1.-smoothstep(.0,.42,e.y));
 if(R.x<R.y*.95)sc=mix(.0,.86,smoothstep(.40,.62,e.y));
 c=mix(c,(c-.5)*1.12+.55,(1.-nt)*.8);c=mix(c,vec3(.016,.036,.085),clamp(sc,0.,1.));c*=1.-dk;
 float out1=max(smoothstep(1.,1.03,q.y),0.);return mix(c,vec3(.012,.022,.05),out1);}
void main(){vec3 a=pic(A,DA,fA,zA,horA,dA,sA,nA,cA);if(M>.001){vec3 b=pic(B,DB,fB,zB,horB,dB,sB,nB,cB);a=mix(a,b,M);}
 a+=(h(gl_FragCoord.xy+fract(T)*91.)-.5)*.014;gl_FragColor=vec4(a,1.);}`;
  let U = {},
    prog,
    W = 0,
    H = 0,
    DP = 1,
    TX = {},
    MD = {},
    Q = quality;
  const ask = {};
  function init() {
    const s = (t, x) => {
      const o = g.createShader(t);
      g.shaderSource(o, x);
      g.compileShader(o);
      return o;
    };
    prog = g.createProgram();
    g.attachShader(prog, s(g.VERTEX_SHADER, VS));
    g.attachShader(prog, s(g.FRAGMENT_SHADER, FS));
    g.bindAttribLocation(prog, 0, "a");
    g.linkProgram(prog);
    if (!g.getProgramParameter(prog, g.LINK_STATUS)) return false;
    g.useProgram(prog);
    const b = g.createBuffer();
    g.bindBuffer(g.ARRAY_BUFFER, b);
    g.bufferData(g.ARRAY_BUFFER, new Float32Array([-1, -1, 3, -1, -1, 3]), g.STATIC_DRAW);
    g.enableVertexAttribArray(0);
    g.vertexAttribPointer(0, 2, g.FLOAT, false, 0, 0);
    for (const k of "A B DA DB R P T M zA zB horA horB dA dB sA sB al nA nB fA fB cA cB F K N V".split(" ")) U[k] = g.getUniformLocation(prog, k);
    ["A", "B", "DA", "DB"].forEach((k, i) => g.uniform1i(U[k], i));
    return true;
  }
  /* a picture is fetched only when its part of the page comes near; a lost one is asked for again after four seconds */
  function fetchPic(k, src, cb) {
    if (ask[k]) return;
    ask[k] = 1;
    const i = new Image();
    i.decoding = "async";
    i.onload = () => {
      if (dead) return;
      const t = g.createTexture();
      g.bindTexture(g.TEXTURE_2D, t);
      g.texImage2D(g.TEXTURE_2D, 0, g.RGB, g.RGB, g.UNSIGNED_BYTE, i);
      for (const [p, v] of [
        [g.TEXTURE_WRAP_S, g.CLAMP_TO_EDGE],
        [g.TEXTURE_WRAP_T, g.CLAMP_TO_EDGE],
        [g.TEXTURE_MIN_FILTER, g.LINEAR],
        [g.TEXTURE_MAG_FILTER, g.LINEAR],
      ])
        g.texParameteri(g.TEXTURE_2D, p, v);
      TX[k] = t;
      cb && cb(i);
      if (RM) once();
    };
    i.onerror = () =>
      setTimeout(() => {
        ask[k] = 0;
        if (RM) once();
      }, 4000);
    i.src = src;
  }
  const want = (s) => {
    const L = lightFor(s);
    fetchPic(s[1] + "_" + L, PICTURES[s[1] + "_" + L]);
    if (s[1] === "W" && shown && sky.train !== "none") cars(sky.train === "blue" ? "blue" : "red", L);
    fetchPic("m" + s[1], DEPTH[s[1]], (i) => {
      const q = document.createElement("canvas");
      q.width = 960;
      q.height = 400;
      const x = q.getContext("2d", { willReadFrequently: true });
      if (!x) return;
      x.drawImage(i, 0, 0, 960, 400);
      MD[s[1]] = x.getImageData(0, 0, 960, 400).data;
    });
  };
  function size() {
    W = innerWidth;
    H = innerHeight;
    DP = Math.min(devicePixelRatio || 1, Q);
    cv.width = W * DP;
    cv.height = H * DP;
    const d = Math.min(devicePixelRatio || 1, Q > 1 ? 2 : 1.5);
    fx.width = W * d;
    fx.height = H * d;
    c.setTransform(d, 0, 0, d, 0, 0);
    g.viewport(0, 0, cv.width, cv.height);
  }
  const place = (k) => placeAt(k, W, H, headerBottom());
  let pm = [0, 0],
    pt = [0, 0],
    al = 0,
    alT = 0;
  function goal() {
    const y = scrollY + H / 2,
      m = ST.map((s) => {
        const e = root.querySelector(s[0]);
        if (e) {
          s.top = e.getBoundingClientRect().top + scrollY;
          s.h = e.offsetHeight;
        } else {
          s.top = 1e9;
          s.h = 1;
        }
        return s;
      });
    let i = 0;
    while (i < m.length - 1 && y > m[i + 1].top) i++; /* change of picture happens while the border between two parts crosses the middle of the screen */
    let j = i,
      t = 0;
    const w = H * 0.42;
    if (i < m.length - 1 && m[i + 1].top - y < w) {
      j = i + 1;
      t = 0.5 - (0.5 * (m[i + 1].top - y)) / w;
    } else if (i > 0 && y - m[i].top < w) {
      j = i;
      i = i - 1;
      t = 0.5 + (0.5 * (y - m[j].top)) / w;
    }
    const pr = (s) => cl((y - s.top + H * 0.2) / (s.h + H * 0.4));
    return { i, j, t: sm(cl(t)), pi: pr(m[i]), pj: pr(m[j]), di: (scrollY - m[i].top) / H, dj: (scrollY - m[j].top) / H };
  }
  const SD = { l: 0, a: 1, b: 2, t: 3 },
    lightFor = (s) => {
      let L = sky.light !== "auto" ? sky.light : s[2] === "own" ? own() : s[2];
      if (s[1] === "M") L = /morn|noon/.test(L) ? "morn" : "night";
      if (s[1] === "C") L = L === "night" ? "night" : "eve";
      return L;
    },
    lit = (s) => {
      const k = s[1] + "_" + lightFor(s);
      return TX[k] && TX["m" + s[1]] ? k : null;
    };
  const near = () => {
    want(ST[G.i]);
    want(ST[G.j]);
    if (!shown) return;
    for (const s of [ST[G.j + 1], ST[G.i - 1]])
      if (s && Math.abs(s.top - scrollY) < H * 2.4) {
        want(s);
        if (s[1] === "M") sheet(lightFor(s));
      }
  };
  // the weather of this week, counted from the moment the picture stands (first a clear valley)
  const WK = WEATHERS.indexOf(weatherOfWeek(new Date()));
  let T0 = -1;
  let G = null,
    Z = [0, 0],
    was = null,
    soft = null,
    lastT = 0;
  function draw(T) {
    G = goal();
    const a = ST[G.i],
      b = ST[G.j];
    /* the scene follows the cursor and breathes a little by itself (his 31 Dec 2026 05:12 word); the words never move */
    pm[0] += (pt[0] + (RM ? 0 : 0.28 * Math.sin(T * 0.45)) - pm[0]) * 0.045;
    pm[1] += (pt[1] + (RM ? 0 : 0.4 * Math.sin(T * 0.31 + 1)) - pm[1]) * 0.045;
    al += (alT - al) * 0.08;
    const ease = 1 - Math.exp(-cl(T - lastT, 0, 0.1) * 4.5); // the same on a fast and a slow screen: all but done after a second
    lastT = T;
    let ka = lit(a),
      kb = lit(b);
    near();
    if (!g || (!ka && !kb)) return;
    let A = a,
      B = b;
    if (!ka) {
      A = b;
      ka = kb;
    }
    if (!kb) {
      B = a;
      kb = ka;
    }
    if (!shown) {
      shown = true;
      onReady && onReady();
    }
    /* a new light comes softly over the old one in about nine tenths of a second (his 31 Dec 2026 05:33 word) */
    let fade = 1;
    if (A === B && !RM) {
      if (was && was[0] === A && was[1] !== ka && TX[was[1]]) soft = { from: was[1], t: T };
      was = [A, ka];
      if (soft) {
        fade = sm(cl((T - soft.t) / FADE_S));
        if (fade >= 1) soft = null;
        else ka = soft.from;
      }
    } else (was = null), (soft = null);
    const idle = RM ? 0 : Math.sin(T * 0.09) * 0.012;
    const pa = A === a ? [G.pi, G.di] : [G.pj, G.dj],
      pb = B === b ? [G.pj, G.dj] : [G.pi, G.di];
    Z = [A[4] + pa[0] * 0.1 + idle, B[4] + pb[0] * 0.1 + idle];
    const one = (s, k, X, z, u, pr) => {
      const f = place(s[1]),
        d = DP;
      g.uniform4f(U["f" + X], f[0] * d, f[1] * d, f[2] * d, f[3] * d);
      g.uniform1f(U["z" + X], z);
      g.uniform1f(U["hor" + X], CAM[s[1]].hor);
      g.uniform1f(U["d" + X], W < H * 0.95 ? sm(cl((pr - 0.12) / 0.4)) * 0.78 : s[3]);
      g.uniform1f(U["s" + X], SD[s[6]]);
      g.uniform3fv(U["c" + X], WEATHER_TINT[k.slice(2)] || WEATHER_TINT.noon);
      g.uniform1f(U["n" + X], /night/.test(k) ? 1 : /eve/.test(k) ? 0.55 : 0);
      g.activeTexture(g.TEXTURE0 + u);
      g.bindTexture(g.TEXTURE_2D, TX[k]);
      g.activeTexture(g.TEXTURE2 + u);
      g.bindTexture(g.TEXTURE_2D, TX["m" + s[1]]);
    };
    one(A, ka, "A", Z[0], 0, pa[1]);
    one(B, kb, "B", Z[1], 1, pb[1]);
    g.uniform2f(U.R, cv.width, cv.height);
    g.uniform2f(U.P, pm[0], pm[1]);
    g.uniform1f(U.T, T % 3600);
    g.uniform1f(U.M, A === B ? (fade < 1 ? fade : 0) : G.t);
    g.uniform1f(U.al, al);
    if (T0 < 0) T0 = T;
    /* the visitor may choose the weather; left alone it follows its own round */
    const wx = sky.weather === "auto" ? (sky.live ?? "auto") : sky.weather;
    const kind = wx === "mist" ? 0 : wx === "cloud" || wx === "rain" || wx === "storm" ? 1 : WK;
    if (kNow < 0 || wf < 0.03) kNow = kind;
    // one weather leaves before another one comes, so mist never jumps into clouds
    const wt = wx === "clear" || wx === "snow" || kNow !== kind ? 0 : wx !== "auto" ? 1 : weatherAmount(T - T0);
    wf = shown && wf >= 0 ? wf + (wt - wf) * ease : wt;
    // it snows, or the visitor asked for flakes; when the snowfall ends its last flakes stay in the air for a while, as they do outside (his 31 Dec 2026 21:21 word)
    if (wx === "snow") linger = true;
    // his switch is the last word: off is off, also on New Year's Day, at night and while the live weather is snow (his 1 Jan 2027 01:47 word)
    const cut = sky.fall === "off";
    if (cut) linger = false;
    const sf = !cut && (wx === "snow" || sky.fall === "on") ? 1 : 0;
    if (sf >= sw || sw < 0.02) linger = wx === "snow";
    sw += (sf - sw) * (linger && sf < sw ? ease * 0.012 : ease);
    damp += ((wx === "rain" ? 1 : wx === "storm" ? 1.5 : 0) - damp) * ease;
    bolt += ((wx === "storm" ? 1 : 0) - bolt) * ease;
    grey += ((wx === "storm" ? 1.7 : wx === "rain" ? 1 : wx === "cloud" ? 0.7 : 0) - grey) * ease;
    g.uniform1f(U.F, RM ? 0 : wf);
    hush += ((cut ? 1 : 0) - hush) * ease * 3;
    if (cut && hush > 0.98) hush = 1;
    const V = (wx === "auto" ? 1 : Math.max(nIn, sw)) * (1 - Math.min(1, hush)), N = RM ? 0 : wx === "auto" ? Math.max(nIn, sw) : 1;
    g.uniform1f(U.V, V);
    const falling = !cut && !RM && (sf > 0 || nIn > 0.3 || (wx === "auto" && /night/.test(G.t < 0.5 ? ka : kb))) ? "1" : "0";
    if (cv.dataset.falling !== falling) cv.dataset.falling = falling;
    g.uniform1f(U.K, kNow);
    g.uniform1f(U.N, N);
    g.drawArrays(g.TRIANGLES, 0, 3);
    c.clearRect(0, 0, W, H);
    const kn = soft ? kb : ka;
    road(T, A, Z[0], A === B ? 1 : 1 - G.t, kn);
    if (A !== B) road(T, B, Z[1], G.t, kb);
    fall(T, A, A === B ? 1 : 1 - G.t, kn);
    if (soft) rail(T, A, Z[0], 1 - fade, ka), rail(T, A, Z[0], fade, kb);
    else rail(T, A, Z[0], A === B ? 1 : 1 - G.t, ka);
    if (A !== B) rail(T, B, Z[1], G.t, kb);
    lines(T, A, Z[0], A === B ? 1 : 1 - G.t, kn);
    if (A !== B) lines(T, B, Z[1], G.t, kb);
    storm(T);
    rain(T);
    ny(T, G.t < 0.5 ? A : B, Z[G.t < 0.5 ? 0 : 1], Math.abs(1 - 2 * G.t), G.t < 0.5 ? ka : kb);
  }
  /* ---------- rain of the live weather: the light goes grey and thin threads of rain fall in the distance, half as strong where the words stand */
  function rain(T) {
    if (grey < 0.02) return;
    c.save();
    c.fillStyle = `rgba(38,54,84,${0.26 * grey})`;
    c.fillRect(0, 0, W, H);
    if (RM || damp < 0.02) return void c.restore();
    const n = Math.round(cl((W * H) / 9000, 50, 170)),
      po = W < H * 0.95;
    c.lineCap = "round";
    for (let i = 0; i < n; i++) {
      const a = Math.sin(i * 127.1 + 3.7) * 43758.5,
        b = Math.sin(i * 311.7 + 1.3) * 24634.6,
        u = a - Math.floor(a),
        v = b - Math.floor(b),
        near = 0.55 + v * 0.75,
        y = ((u + T * near * 0.95) % 1.15) * H - H * 0.08,
        x = v * W * 1.1 - y * 0.07,
        l = H * 0.028 * near,
        word = po ? (y > H * 0.4 ? 0.2 : 1) : x < W * 0.46 ? 0.45 : 1;
      c.strokeStyle = `rgba(214,230,250,${(0.34 * near * word * damp).toFixed(3)})`;
      c.lineWidth = 0.7 * near;
      c.beginPath();
      c.moveTo(x, y);
      c.lineTo(x - l * 0.07, y + l);
      c.stroke();
    }
    c.restore();
  }
  /* ---------- a storm: far lightning behind the peaks, one soft glow in about eleven seconds that swells and fades, never a hard or repeated flash */
  function storm(T) {
    if (RM || bolt < 0.05) return;
    const R = 11,
      k = Math.floor(T / R),
      t = (T % R) - 5,
      f = (n) => {
        const v = Math.sin((k + 1) * n) * 43758.5;
        return v - Math.floor(v);
      };
    if (t < 0 || t > 1.5) return;
    const e = (t < 0.22 ? t / 0.22 : Math.exp(-(t - 0.22) * 3.2)) * bolt,
      x0 = W * (W < H * 0.95 ? 0.15 + f(12.9) * 0.7 : 0.56 + f(12.9) * 0.4),
      y0 = headerBottom(),
      len = H * (0.12 + f(39.3) * 0.08);
    c.save();
    const q = c.createRadialGradient(x0, y0, 0, x0, y0, H * 0.55);
    q.addColorStop(0, `rgba(196,214,255,${(0.34 * e).toFixed(3)})`);
    q.addColorStop(1, "rgba(150,180,250,0)");
    c.fillStyle = q;
    c.fillRect(0, y0, W, H * 0.6);
    c.lineJoin = "round";
    for (const [w, al] of [
      [5, 0.16],
      [1.5, 0.85],
    ]) {
      c.strokeStyle = `rgba(232,240,255,${(al * e).toFixed(3)})`;
      c.lineWidth = w;
      c.beginPath();
      c.moveTo(x0, y0);
      for (let i = 1; i <= 8; i++) c.lineTo(x0 + (f(i * 7.7) - 0.5) * len * 0.42 + (i / 8) * len * (f(5.1) - 0.5), y0 + (i / 8) * len);
      c.stroke();
    }
    c.restore();
  }
  /* ---------- now and then a falling star, only in the night sky and only on the side without words */
  function fall(T, s, a, key) {
    if (RM || s[1] !== "W" || !/night/.test(key) || a < 0.5 || damp > 0.05 || (wf > 0.5 && kNow === 1)) return;
    const R = 27,
      k = Math.floor((T - T0) / R),
      t = ((T - T0) % R) - 9;
    if (t < 0 || t > 0.9) return;
    const u = t / 0.9,
      po = W < H * 0.95,
      f = (n) => {
        const v = Math.sin((k + 1) * n) * 43758.5;
        return v - Math.floor(v);
      },
      x = W * ((po ? 0.3 : 0.86) + f(12.9) * (po ? 0.6 : 0.12)) - u * W * 0.1,
      y = headerBottom() + 8 + f(78.2) * H * 0.03 + u * H * 0.05,
      e = Math.sin(u * Math.PI) * a,
      q = c.createLinearGradient(x, y, x + W * 0.055, y - H * 0.028);
    q.addColorStop(0, `rgba(240,247,255,${0.9 * e})`);
    q.addColorStop(1, "rgba(190,215,255,0)");
    c.strokeStyle = q;
    c.lineWidth = 1.6;
    c.lineCap = "round";
    c.beginPath();
    c.moveTo(x, y);
    c.lineTo(x + W * 0.055, y - H * 0.028);
    c.stroke();
  }

  /* ---------- the red train on the stone bridge behind the A (his 31 Dec 2026 05:00 word). One rendered side picture of the train is laid along the
     curve of the bridge in narrow slices, so it bends with the track and moves smoothly at any speed. */
  const VP = [
      [1250, 1480],
      [600, 1200],
      [-1500, 2300],
    ],
    VZ = 74,
    BIG = 1.9 /* a little larger than life: from the shore it would be a thread */,
    TLEN = 169.3 * BIG,
    vat = (t) => [0, 1].map((i) => (1 - t) ** 2 * VP[0][i] + 2 * t * (1 - t) * VP[1][i] + t * t * VP[2][i]),
    VL = [0];
  for (let i = 1; i <= 200; i++) {
    const a = vat((i - 1) / 200),
      b = vat(i / 200);
    VL.push(VL[i - 1] + Math.hypot(b[0] - a[0], b[1] - a[1]));
  }
  const at = (s) => {
      let i = 1;
      while (i < 200 && VL[i] < s) i++;
      return vat((i - 1 + (s - VL[i - 1]) / (VL[i] - VL[i - 1])) / 200);
    },
    CARS = {},
    cars = (t, l) => {
      if (!CARS[t + l]) {
        const i = new Image();
        i.decoding = "async";
        i.src = RAIL[t][l];
        CARS[t + l] = i;
      }
      return CARS[t + l];
    };
  function rail(T, s, z, a, key) {
    if (s[1] !== "W" || a < 0.02 || !shown || sky.train === "none") return;
    const l = key.slice(2),
      im = cars(sky.train === "blue" ? "blue" : "red", l);
    if (!im.complete || !im.naturalWidth) return;
    const dark = l === "night" || l === "eve",
      tot = VL[200],
      head = ((RM ? 0 : T - T0) * 24 + 560) % (tot + TLEN),
      n = 110,
      sw = im.naturalWidth / n,
      sh = im.naturalHeight,
      M = MD.W;
    let front = null,
      pv = null;
    for (let i = n; i >= 0; i--) {
      const q = head - (i / n) * TLEN;
      if (q < 0 || q > tot) {
        pv = null;
        continue;
      }
      const [x, y] = at(q),
        lo = toS(s, z, [x, y, VZ - 0.2 * BIG]),
        hi = toS(s, z, [x, y, VZ + 5.95 * BIG]);
      if (!lo || !hi) {
        pv = null;
        continue;
      }
      if (pv && lo[0] < W + 20 && pv[0] > -20 && !hid("W", [0, 0, lo[2] + 0.004, (lo[3] + pv[3]) / 2, (lo[4] + hi[4]) / 2])) {
        const w = pv[0] - lo[0];
        c.globalAlpha = a;
        c.drawImage(im, i * sw, 0, sw, sh, lo[0], hi[1], w + 0.5, lo[1] - hi[1]);
        if (i === 0) front = [lo[0], mix(lo[1], hi[1], 0.3), lo[1] - hi[1]];
      }
      pv = lo;
    }
    if (dark && front) {
      /* the lamp at the front: a soft beam along the track */
      const [x, y, k] = front,
        b = c.createLinearGradient(x, 0, x - k * 9, 0);
      b.addColorStop(0, `rgba(255,226,176,${0.5 * a})`);
      b.addColorStop(1, "rgba(255,226,176,0)");
      c.globalAlpha = 1;
      c.globalCompositeOperation = "lighter";
      c.fillStyle = b;
      c.beginPath();
      c.moveTo(x, y - k * 0.06);
      c.lineTo(x - k * 9, y - k * 0.8);
      c.lineTo(x - k * 9, y + k * 0.55);
      c.lineTo(x, y + k * 0.06);
      c.fill();
      const g1 = c.createRadialGradient(x, y, 0, x, y, k * 0.9);
      g1.addColorStop(0, `rgba(255,244,220,${0.95 * a})`);
      g1.addColorStop(0.25, `rgba(255,220,160,${0.4 * a})`);
      g1.addColorStop(1, "rgba(255,200,130,0)");
      c.fillStyle = g1;
      c.fillRect(x - k, y - k, k * 2, k * 2);
      c.globalCompositeOperation = "source-over";
    }
    c.globalAlpha = 1;
  }

  /* ---------- messages as lines of light: over the lake, through the tower, out past the mountains */
  let sd = 5;
  const rn = () => (sd = (sd * 16807) % 2147483647) / 2147483647,
    GX = 230,
    GY = 1128,
    LN = Array.from({ length: W0() }, (_, i) => {
      const s = rn() < 0.62 ? -1 : 1;
      return {
        x0: s * (260 + rn() * 1150),
        y0: 330 + rn() * 420,
        z0: 4 + rn() * 20,
        jx: (rn() - 0.5) * 38,
        zg: 14 + rn() * 54,
        dx: (rn() - 0.5) * 3800,
        dz: 900 + rn() * 1300,
        v: 0.045 + rn() * 0.045,
        o: rn(),
        k: i % 4 === 0 ? 1 : 0,
        w: 0.8 + rn() * 0.9,
      };
    });
  function W0() {
    return innerWidth < 800 ? 30 : 64;
  }
  const cr = (l, t, R) => {
    if (R && t < 0.62) {
      const v = 0.07 + (0.93 * t) / 0.62;
      return [96 + (GX - 96) * v + l.jx * (0.35 + 0.65 * v), 800 + (GY - 800) * v, 27 + (l.zg - 27) * v];
    }
    if (t < 0.62) {
      const q = t / 0.62,
        u = 1 - q;
      return [GX + l.jx + l.x0 * Math.pow(u, 1.9), l.y0 + (GY - l.y0) * (1 - Math.pow(u, 1.25)), l.zg + (l.z0 - l.zg) * Math.pow(u, 1.4)];
    }
    if (t < 0.83) {
      const q = sm((t - 0.62) / 0.21);
      return [GX + l.jx * (1 - q) * 0.8, GY - 34 * (1 - q * 0.55), mix(l.zg, 268, q)];
    }
    const r = (t - 0.83) / 0.17,
      w = 1 - (1 - r) * (1 - r);
    return [GX + l.dx * 0.035 * w, GY - 14 + l.jx * w, 268 + (70 + l.dz * 0.045) * w - 46 * r * r];
  };
  function toS(s, z, q) {
    const m = CAM[s[1]],
      p = proj(m, q);
    if (!p) return null;
    const f = place(s[1]),
      d = p[2],
      fo = [0.62, m.hor - 0.06];
    const x = fo[0] + (p[0] - pm[0] * 0.019 * (d - 0.3) - fo[0]) * (1 + z * (0.55 + 0.3 * d)),
      y = fo[1] + (p[1] - pm[1] * 0.009 * (d - 0.3) - fo[1]) * (1 + z * (0.55 + 0.3 * d));
    return [f[0] + x * f[2], f[1] + y * f[3], d, p[0], p[1]];
  }
  const hid = (k, p) => {
    const M = MD[k];
    if (!M || p[3] < 0 || p[3] > 1 || p[4] < 0 || p[4] > 1) return false;
    const i = (((p[4] * 399) | 0) * 960 + ((p[3] * 959) | 0)) * 4;
    return M[i] / 255 > p[2] + 0.018 && M[i + 1] < 128;
  };
  const SB = {},
    RG = [
      ["TLS 1.3", 0.9],
      ["DMARC", 0.7],
      ["SPF", 0.51],
      ["DKIM", 0.34],
    ];
  function lines(T, s, z, a, key) {
    const st = s[5] * a;
    if (a < 0.02) return;
    const day = /noon|morn/.test(key);
    if (st > 0.02) {
      c.globalCompositeOperation = "lighter";
      c.lineCap = "round";
      const into = s[1] === "W" && s[0] !== "#seal" && s[7] !== "g"; // on the wide picture the messages go into the A and stay there, so its tip stays clean
      for (const l of into ? LN.filter((_, i) => i % 2 === 0) : LN) {
        const h = (T * l.v + l.o) % 1.18,
          n = 20,
          ln = 0.17;
        let pv = null;
        for (let i = 0; i <= n; i++) {
          const t = h - ln * (1 - i / n);
          if (t < 0 || t > (s[0] === "#seal" || s[7] === "g" ? 0.615 : into ? 0.47 : 1)) {
            pv = null;
            continue;
          }
          const w = cr(l, t, s[0] === "#seal" || s[7] === "g"),
            p = toS(s, z, w);
          if (!p || hid(s[1], p)) {
            pv = null;
            continue;
          }
          if (pv) {
            const lf = s[6] === "l" && W > H * 0.95 ? sm(cl((p[0] / W - 0.54) / 0.1)) : 1,
              e = i / n,
              wd = cl(p[2] * 2.6, 0.5, 2.6) * l.w,
              al2 = lf * e * e * st * (into ? cl((Math.abs(w[0] - GX) - 90) / 110) : 1) * (day ? 0.85 : 0.95) * (into && t > 0.31 ? cl((0.47 - t) / 0.16) : t > 0.9 ? cl((1 - t) / 0.1) : 1);
            c.strokeStyle = l.k ? `rgba(255,186,112,${al2})` : `rgba(176,214,255,${al2})`;
            c.lineWidth = wd;
            c.beginPath();
            c.moveTo(pv[0], pv[1]);
            c.lineTo(p[0], p[1]);
            c.stroke();
            if (w[1] < GY - 190 && i % 2) {
              const r = toS(s, z, [w[0], w[1], -w[2]]);
              if (r && r[1] < H) {
                c.strokeStyle = l.k ? `rgba(255,170,90,${al2 * 0.16})` : `rgba(150,195,255,${al2 * 0.16})`;
                c.lineWidth = 1;
                c.beginPath();
                c.moveTo(r[0] - 9, r[1]);
                c.lineTo(r[0] + 9, r[1]);
                c.stroke();
              }
            }
          }
          pv = p;
          if (i === n && !(into && t > 0.39) && !(s[6] === "l" && W > H * 0.95 && p[0] < W * 0.56)) {
            const r = cl(p[2] * 9, 1.5, 9);
            const gr = c.createRadialGradient(p[0], p[1], 0, p[0], p[1], r);
            gr.addColorStop(0, `rgba(255,255,255,${st})`);
            gr.addColorStop(0.3, l.k ? `rgba(255,190,110,${st * 0.5})` : `rgba(170,212,255,${st * 0.5})`);
            gr.addColorStop(1, "rgba(0,0,0,0)");
            c.fillStyle = gr;
            c.fillRect(p[0] - r, p[1] - r, r * 2, r * 2);
          }
        }
      }
      c.globalCompositeOperation = "source-over";
    }
    if (s[0] === "#seal" || s[7] === "g")
      for (let i = 0; i < 4; i++) {
        const [nm, v] = RG[i],
          Y = 800 + (GY - 800) * v,
          X = 96 + (GX - 96) * v,
          ZZ = 27 + 17 * v,
          R = 25 + 5 * v;
        let fl = 0;
        for (const l of LN) {
          const h = (T * l.v + l.o) % 1.18;
          if (h < 1) {
            const w = cr(l, h, 1);
            fl = Math.max(fl, 1 - Math.abs(w[1] - Y) / 60);
          }
        }
        const u = 3 - i,
          hs = 3 + u * 6,
          zt = 64 - u * 11,
          hf = (q) => 40 - 0.424 * (q - 3) - hs,
          pt = [
            [-hf(3), 3],
            [-hf(zt), zt],
            [hf(zt), zt],
            [hf(3), 3],
          ].map((q) => toS(s, z, [GX + q[0] * 0.926, GY - 6 - q[0] * 0.378, q[1]]));
        if (pt.some((q) => !q)) continue;
        const w1 = Math.max(1.2, (pt[3][0] - pt[0][0]) * 0.012);
        c.beginPath();
        pt.forEach((q, k) => (k ? c.lineTo(q[0], q[1]) : c.moveTo(q[0], q[1])));
        c.lineJoin = "round";
        c.strokeStyle = `rgba(${fl > 0.1 ? "255,214,160" : "206,228,255"},${a * (0.6 + 0.4 * cl(fl))})`;
        c.lineWidth = w1 + cl(fl) * w1 * 0.7;
        c.shadowColor = "rgba(150,200,255,.9)";
        c.shadowBlur = 10;
        c.stroke();
        c.shadowBlur = 0;
        const bd = (SB[nm] = SB[nm] || [...root.querySelectorAll("#seal *")].filter((e) => !e.children.length && e.textContent.trim() === nm)[0]);
        if (bd) bd.style.boxShadow = fl > 0.1 ? `0 0 ${14 * cl(fl)}px rgba(255,206,140,.75)` : "";
      }
  }
  /* ---------- the way in: owners' cars first, their trucks behind them, under the sign and into the A */
  const RP = (s, u, z = 0) => [230 + 0.12187 * s + 0.99255 * u, 1128 - 0.99255 * s + 0.12187 * u, 7 + z],
    KEY = {};
  for (const l of ["morn", "night"])
    for (const v of ROAD_SPRITES[l])
      (KEY[l + v[0]] = KEY[l + v[0]] || []).push({
        s: v[1],
        u: v[2],
        x0: v[3],
        y0: v[4],
        x1: v[5],
        y1: v[6],
        r: [v[7], v[8], v[9], v[10]],
        g: proj(CAM.M, RP(v[1], v[2])),
      });
  /* the sheets of the cars and trucks are fetched only when the road comes near */
  const SHEET = {},
    sheet = (l) => {
      if (!SHEET[l]) {
        const i = new Image();
        i.decoding = "async";
        i.src = ROAD[l];
        SHEET[l] = i;
      }
      return SHEET[l];
    };
  const TRAIN = [
      [3, 0],
      [0, 7],
      [4, 62],
      [1, 69],
      [3, 124],
      [2, 131],
    ],
    LEN = 205,
    mp = (s, z, x, y, d) => {
      const f = place(s[1]),
        o = [0.62, CAM[s[1]].hor - 0.06],
        k = 1 + z * (0.55 + 0.3 * d);
      return [f[0] + (o[0] + (x - pm[0] * 0.019 * (d - 0.3) - o[0]) * k) * f[2], f[1] + (o[1] + (y - pm[1] * 0.009 * (d - 0.3) - o[1]) * k) * f[3]];
    };
  const DD = (q) => {
    const p = CAM.M.p,
      f = CAM.M.f;
    return (q[0] - p[0]) * f[0] + (q[1] - p[1]) * f[1];
  };
  const SG = (() => {
    const o = RP(300, 0),
      a = (19 * Math.PI) / 180;
    return [
      [-16.7, 10.05],
      [16.7, 10.05],
      [16.7, 20.8],
      [-16.7, 20.8],
    ].map(([x, z]) => [o[0] + Math.cos(a) * x, o[1] + Math.sin(a) * x, 7 + z]);
  })();
  function road(T, s, z, a, key) {
    if (s[1] !== "M" || a < 0.02) return;
    const l = /night/.test(key) ? "night" : "morn",
      im = sheet(l),
      L = [];
    if (!im.complete || !im.naturalWidth) return;
    for (let k = 0; k < 3; k++)
      for (const [c0, o] of TRAIN) {
        const q = 375 + LEN - ((T * 8.5 + k * LEN - o + 4e3) % (LEN * 3));
        if (q < 376 && q > 4) L.push([c0, q]);
      }
    L.sort((x, y) => x[1] - y[1]);
    c.save();
    c.globalAlpha = a;
    for (const [m, q] of L) {
      const K = KEY[l + m];
      if (!K) continue;
      const u = K[0].u,
        w = RP(q, u),
        G0 = proj(CAM.M, w);
      if (!G0) continue;
      let b = K[0],
        bd = 9;
      for (const k of K) {
        const e = Math.abs(Math.log(DD(RP(k.s, u)) / DD(w)));
        if (e < bd) {
          bd = e;
          b = k;
        }
      }
      const ra = DD(RP(b.s, u)) / DD(w),
        X = (k) => G0[0] + (k - b.g[0]) * ra,
        Y = (k) => G0[1] + (k - b.g[1]) * ra,
        p = mp(s, z, X(b.x0), Y(b.y0), G0[2]),
        e = mp(s, z, X(b.x1), Y(b.y1), G0[2]);
      c.save();
      c.globalAlpha = a * cl((q - 4) / 22);
      if (q < 298) {
        c.beginPath();
        c.rect(0, 0, W, H);
        SG.map((v) => toS(s, z, v)).forEach((v, i) => (i ? c.lineTo(v[0], v[1]) : c.moveTo(v[0], v[1])));
        c.closePath();
        c.clip("evenodd");
      }
      c.drawImage(im, b.r[0], b.r[1], b.r[2], b.r[3], p[0], p[1], e[0] - p[0], e[1] - p[1]);
      c.restore();
      if (l === "night") {
        const r = toS(s, z, RP(q - 9, u, 1.2));
        if (r) {
          const R = cl(900 / DD(w), 3, 34);
          c.globalCompositeOperation = "lighter";
          const gr = c.createRadialGradient(r[0], r[1], 0, r[0], r[1], R);
          gr.addColorStop(0, "rgba(255,214,150,.30)");
          gr.addColorStop(1, "rgba(0,0,0,0)");
          c.fillStyle = gr;
          c.fillRect(r[0] - R, r[1] - R, R * 2, R * 2);
          c.globalCompositeOperation = "source-over";
        }
      }
    }
    c.restore();
  }
  /* ---------- New Year: from the visitor's own midnight, for the whole of 1 January, out of the top of the A, in the colours of the A */
  const YR = () => {
      const d = new Date();
      return d.getMonth() === 11 ? d.getFullYear() + 1 : d.getFullYear();
    },
    nyOn = () => nyWant;
  const PAL = [
      ["#FFFFFF", "#BCD6FF"],
      ["#9CCBFF", "#4A76C4"],
      ["#5F92E0", "#C9DBFA"],
      ["#FFC27A", "#FFF1DC"],
      ["#DCE8FA", "#7FA8E8"],
    ],
    SH = [],
    PT = [];
  let nx = 0,
    lt = 0,
    nIn = 0;

  const hb = () => Math.max(0, headerBottom());
  function burst(x, y, p, R) {
    const n = W < 800 ? 46 : 78,
      k = Math.random();
    for (let i = 0; i < n; i++) {
      const a = Math.random() * 6.283,
        v = (k < 0.3 ? 1 : Math.sqrt(Math.random()) * 0.75 + 0.25) * R;
      PT.push([x, y, Math.cos(a) * v, Math.sin(a) * v, 0, 1.5 + Math.random() * 1.1, p[i % 3 ? 0 : 1], k > 0.75]);
    }
  }
  function ny(T, s, z, a, key) {
    const on = nyOn();
    if (!on && nIn <= 0 && !PT.length && !SH.length) {
      lt = T;
      return;
    }
    const dt = Math.min(0.05, Math.max(0, T - lt));
    lt = T;
    const top = toS(s, z, [GX, GY, 268]) || [W * 0.72, H * 0.35],
      day = /noon|morn/.test(key),
      po = W < H * 0.95,
      sc = Math.min(W, H),
      hd = hb();
    nIn = on ? Math.min(1, nIn + dt * 0.9 || (RM ? 1 : 0)) : RM ? 0 : Math.max(0, nIn - dt * 0.7);
    if (on && !RM && T > nx && a > 0.6) {
      nx = T + 0.35 + Math.random() * 0.75;
      const n = Math.random() < 0.25 ? 3 : 1;
      for (let i = 0; i < n; i++) {
        const x = cl(top[0] + (Math.random() - 0.5) * (po ? W * 0.9 : W * 0.5), po ? 20 : W * 0.52, W - 20),
          y = hd + (po ? 44 : 18) + Math.random() * (po ? Math.max(30, Math.min(H * 0.2, top[1] + 40) - hd - 44) : Math.max(60, H * 0.42 - hd));
        SH.push([top[0], top[1], x, y, 0, 0.75 + Math.random() * 0.35, PAL[(Math.random() * PAL.length) | 0]]);
      }
    }
    c.save();
    c.lineCap = "round";
    /* the sky darkens a little by day, so the light can be seen */
    if (nIn && day) {
      const g2 = c.createLinearGradient(0, 0, 0, H * 0.62);
      g2.addColorStop(0, `rgba(6,12,32,${0.62 * nIn * a})`);
      g2.addColorStop(1, "rgba(6,12,32,0)");
      c.fillStyle = g2;
      c.fillRect(0, 0, W, H * 0.62);
    }
    c.globalCompositeOperation = "lighter";
    for (let i = SH.length - 1; i >= 0; i--) {
      const q = SH[i];
      q[4] += dt / q[5];
      const e = (t) => {
          const u = 1 - (1 - t) * (1 - t);
          return [mix(q[0], q[2], t * 0.9 + t * t * 0.1), mix(q[1], q[3], u)];
        },
        h = e(Math.min(1, q[4]));
      for (let k = 0; k < 9; k++) {
        const t0 = Math.max(0, q[4] - 0.022 * (k + 1)),
          t1 = Math.max(0, q[4] - 0.022 * k),
          A = e(Math.min(1, t0)),
          B = e(Math.min(1, t1));
        c.globalAlpha = a * (1 - k / 9);
        c.strokeStyle = q[6][1];
        c.lineWidth = 2.4 - k * 0.2;
        c.beginPath();
        c.moveTo(...A);
        c.lineTo(...B);
        c.stroke();
      }
      if (q[4] >= 1) {
        burst(h[0], h[1], q[6], sc * (0.16 + Math.random() * 0.15));
        SH.splice(i, 1);
      }
    }
    const wl = place(s[1])[1] + place(s[1])[3] * CAM[s[1]].hor;
    for (let i = PT.length - 1; i >= 0; i--) {
      const q = PT[i];
      q[4] += dt;
      const t = q[4] / q[5];
      if (t >= 1) {
        PT.splice(i, 1);
        continue;
      }
      const P = (v) => {
          const w = 1 - Math.exp(-2.6 * v);
          return [q[0] + q[2] * w, q[1] + q[3] * w + sc * 0.055 * v * v];
        },
        A = P(Math.max(0, q[4] - 0.09)),
        B = P(q[4]),
        al2 = a * (1 - t * t) * (q[7] && t > 0.4 ? 0.35 + 0.65 * Math.abs(Math.sin(T * 26 + i)) : 1);
      c.globalAlpha = al2;
      c.strokeStyle = q[6];
      c.lineWidth = 2.1 * (1 - t * 0.5);
      c.beginPath();
      c.moveTo(...A);
      c.lineTo(...B);
      c.stroke();
      if (i % 4 === 0) {
        const ry = wl + (wl - B[1]) * 0.55;
        if (ry < H) {
          c.globalAlpha = al2 * 0.16;
          c.beginPath();
          c.moveTo(B[0] - 7, ry);
          c.lineTo(B[0] + 7, ry);
          c.stroke();
        }
      }
    }
    c.globalCompositeOperation = "source-over";
    c.globalAlpha = 1;
    if (nIn > 0) {
      const y = YR(),
        cx = po ? W / 2 : cl(top[0], W * 0.62, W * 0.76),
        e = sm(nIn) * a,
        f1 = po ? Math.min(27, W * 0.066) : cl(W * 0.029, 24, 44),
        f2 = po ? 0 : f1 * 2.35,
        y0 = hd + (po ? 34 : f1 * 1.5);
      c.textAlign = "center";
      c.textBaseline = "alphabetic";
      c.globalAlpha = e;
      const lg = (x, w) => {
        const g3 = c.createLinearGradient(x - w / 2, 0, x + w / 2, 0),
          sh = ((T * 0.11) % 1.5) - 0.25;
        g3.addColorStop(0, "#8FB8F2");
        g3.addColorStop(0.38, "#FFFFFF");
        g3.addColorStop(0.72, "#A9C8F7");
        g3.addColorStop(1, "#FFC98A");
        return g3;
      };
      const tx = (t, x, yy, sz, wt) => {
        c.font = `${wt} ${sz}px Inter,system-ui,sans-serif`;
        const w = c.measureText(t).width;
        c.shadowColor = "rgba(70,130,255,.9)";
        c.shadowBlur = sz * 0.55;
        c.fillStyle = "rgba(8,18,44,.55)";
        c.fillText(t, x, yy);
        c.shadowBlur = 0;
        c.lineWidth = Math.max(3, sz * 0.09);
        c.strokeStyle = "rgba(6,14,36,.55)";
        c.lineJoin = "round";
        c.strokeText(t, x, yy);
        c.fillStyle = lg(x, w);
        c.fillText(t, x, yy);
      };
      /* the country that has just reached the year stands under the greeting, as large as the space allows */
      const under = (yy, sz, room) => {
        if (!nyWords) return;
        c.font = `700 ${sz}px Inter,system-ui,sans-serif`;
        tx(nyWords, cx, yy, Math.min(sz, (sz * room) / c.measureText(nyWords).width), 700);
      };
      if (po) under(y0 + f1 * 1.15, f1 * 0.72, W - 40);
      else under(y0 + f2 * 0.98 + f1 * 0.95, f1 * 0.62, W * 0.4);
      if (po) tx(`HAPPY NEW YEAR ${y}`, cx, y0, f1, 800);
      else {
        tx("HAPPY NEW YEAR", cx, y0, f1, 800);
        tx(String(y), cx, y0 + f2 * 0.98, f2, 800);
      }
    }
    c.restore();
  }

  const once = () => {
    if (!dead && W && !raf)
      raf = requestAnimationFrame(() => {
        raf = 0;
        if (!dead) draw(0);
      });
  };
  /* slow machines get a lighter picture by themselves, and a very slow one a still picture that moves only with the page */
  let fr = 0,
    ft = performance.now();
  function loop(t) {
    raf = 0;
    if (dead || RM) return;
    draw(t / 1000);
    if (++fr === 50) {
      const ms = (performance.now() - ft) / 50;
      if (ms > 30 && ms < 900) {
        if (Q > 0.6) {
          Q = Math.max(0.6, Q * 0.78);
          // a new size empties the canvas: the picture is drawn again in the same moment, so nobody sees it go black
          size();
          draw(t / 1000);
        } else if (ms > 70) {
          RM = true;
          once();
          return;
        }
      }
      fr = 0;
      ft = performance.now();
    }
    raf = requestAnimationFrame(loop);
  }
  const onSize = () => {
      size();
      if (RM) once();
    },
    onMove = (e) => {
      pt = [(e.clientX / W - 0.5) * 2, (e.clientY / H - 0.5) * 2];
    },
    onScroll = () => {
      if (RM) once();
    },
    onSee = () => {
      fr = 0;
      ft = performance.now();
    },
    onLost = (e) => {
      e.preventDefault();
      dead = true;
      cancelAnimationFrame(raf);
    };
  if (!init()) return null;
  size();
  addEventListener("resize", onSize);
  addEventListener("pointermove", onMove, { passive: true });
  addEventListener("scroll", onScroll, { passive: true });
  document.addEventListener("visibilitychange", onSee);
  cv.addEventListener("webglcontextlost", onLost);
  if (RM) once();
  else raf = requestAnimationFrame(loop);
  return {
    year(on, words) {
      nyWant = on;
      nyWords = words || "";
      // a show that ends lets its last lights fall by themselves
      if (RM) SH.length = PT.length = 0;
      if (RM) once();
    },
    sky(v) {
      sky = v;
      if (RM) once();
    },
    refuse(on) {
      alT = on ? 1 : 0;
      if (RM) once();
    },
    stop() {
      dead = true;
      cancelAnimationFrame(raf);
      removeEventListener("resize", onSize);
      removeEventListener("pointermove", onMove);
      removeEventListener("scroll", onScroll);
      document.removeEventListener("visibilitychange", onSee);
      cv.removeEventListener("webglcontextlost", onLost);
      for (const k in TX) g.deleteTexture(TX[k]);
      g.deleteProgram(prog);
    },
  };
}

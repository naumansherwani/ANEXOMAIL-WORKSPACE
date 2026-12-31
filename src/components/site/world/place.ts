/**
 * Where a picture stands on the screen. The engine asks this, and the still picture that is there before the engine (his 31 Dec 2026 05:03 word: the page
 * took time to draw) stands in the very same place, so nothing jumps when the living picture takes over.
 */
import { PICTURES } from "./world-pictures";

export type View = "W" | "C" | "M" | "H";
/** as = width over height, hor = the water line, ax = the middle of the tower. W is a wide picture, so the mountain tops stay in view below the header. */
export const FRAME: Record<View, { as: number; hor: number; ax: number }> = {
  W: { as: 2.4, hor: 0.785, ax: 0.648 },
  C: { as: 16 / 9, hor: 0.8, ax: 0.66 },
  M: { as: 16 / 9, hor: 0.66, ax: 0.66 },
  H: { as: 16 / 9, hor: 0.9, ax: 0.6 },
};

export function placeAt(k: View, W: number, H: number, headerBottom: number): [number, number, number, number] {
  const m = FRAME[k],
    cl = (v: number, a: number, b: number) => Math.min(b, Math.max(a, v)),
    po = W < H * 0.95;
  let w: number, h: number;
  if (po) {
    h = H * (k === "C" ? 0.7 : 0.6);
    w = h * m.as;
  } else {
    w = k === "W" ? Math.max(W * 1.03, H * 1.01 * m.as) : Math.max(W * 1.08, H * 1.05 * m.as);
    h = w / m.as;
  }
  const x = cl(W * (po ? 0.5 : 0.745) - m.ax * w, W - w, 0);
  let y = po ? 0 : Math.min(0, Math.max(H - h, H * (k === "W" ? m.hor : 0.8) - m.hor * h));
  if (k === "M") y = Math.max(y, Math.min(H * 0.12, Math.max(0, headerBottom) + 14 - 0.113 * h));
  return [x, y, w, h];
}

/* The same sum as plain text, because it runs in the page before any file of the site has arrived. A test holds the two together. */
export const PLACE_JS = `function(k,m,W,H,hb){
var c=function(v,a,b){return Math.min(b,Math.max(a,v))},po=W<H*.95,w,h,y;
if(po){h=H*(k==="C"?.7:.6);w=h*m.as}
else{w=k==="W"?Math.max(W*1.03,H*1.01*m.as):Math.max(W*1.08,H*1.05*m.as);h=w/m.as}
var x=c(W*(po?.5:.745)-m.ax*w,W-w,0);
y=po?0:Math.min(0,Math.max(H-h,H*(k==="W"?m.hor:.8)-m.hor*h));
if(k==="M")y=Math.max(y,Math.min(H*.12,Math.max(0,hb)+14-.113*h));
return[x,y,w,h]}`;

/** The script of the still picture: it sits directly after its own element, so it runs while the page is still arriving. */
export function stillScript(view: View, light: string): string {
  const pics = Object.fromEntries(Object.entries(PICTURES).filter(([k]) => k.startsWith(`${view}_`)).map(([k, v]) => [k.slice(2), v]));
  return `(function(){try{var e=document.querySelector(".aw-still"),d=new Date(),h=d.getHours()+d.getMinutes()/60,L=${JSON.stringify(light)},q="",P=${JSON.stringify(pics)};if(!e||e.style.backgroundImage)return;
try{q=JSON.parse(localStorage.getItem("anx.clock")||"{}").light}catch(x){}if(L==="own"&&/^(morn|noon|eve|night)$/.test(q))L=q;if(L==="own")L=h<5.3||h>=19.3?"night":h<9.5?"morn":h<16.3?"noon":"eve";if(!P[L])L=${JSON.stringify(view)}==="M"?(/morn|noon/.test(L)?"morn":"night"):(L==="night"?"night":"eve");
var a=document.querySelector(".aw header"),b=(${PLACE_JS})(${JSON.stringify(view)},${JSON.stringify(FRAME[view])},innerWidth,innerHeight,a?a.getBoundingClientRect().bottom:118);
e.style.backgroundImage="url("+P[L]+")";e.style.backgroundPosition=b[0]+"px "+b[1]+"px";e.style.backgroundSize=b[2]+"px "+b[3]+"px";e.setAttribute("data-l",L)}catch(x){}})()`;
}

/** The face of the clock: the six package colours round the A. The words and numbers never come from here, only fixed drawing. */
export const SIX: [string, string][] = [["Basic", "#8F92FF"], ["Pro", "#4C86FF"], ["Business", "#7FA9EA"], ["Business Max", "#DDEBFF"], ["Business Pro", "#FF9A4A"], ["Business Premium", "#D98652"]];
const A = `<path d="M32 4 L61 59 L45.5 59 L32 32 L18.5 59 L3 59 Z" fill="url(#ka)" stroke="url(#ke)" stroke-width="2.4"/><path d="M32 19 L43 41 L21 41 Z" fill="url(#kb)" stroke="url(#ke)" stroke-width="1.8"/><path d="M9 52 L56 33" stroke="#eef3fa" stroke-width="2"/>`;
const DEF = `<defs><linearGradient id="ka" x1="12" y1="4" x2="54" y2="60" gradientUnits="userSpaceOnUse"><stop stop-color="#4a76c4"/><stop offset="1" stop-color="#1b3666"/></linearGradient><linearGradient id="kb"><stop stop-color="#35578f"/><stop offset="1" stop-color="#13284c"/></linearGradient><linearGradient id="ke" x1="4" y1="4" x2="60" y2="60" gradientUnits="userSpaceOnUse"><stop stop-color="#fff"/><stop offset="1" stop-color="#9fb2cf"/></linearGradient></defs>`;
export function dial(look: string) {
  if (look === "a") return `<svg viewBox="0 0 64 64" class="sk-d">${DEF}${A}<path class="sk-run" pathLength="60" d="M32 4 L61 59 L45.5 59 L32 32 L18.5 59 L3 59 Z" fill="none" stroke-width="5" stroke-linecap="round" stroke-dasharray="7 53"/></svg>`;
  const arc = (i: number) => { const p = (d: number) => { const t = ((d - 90) * Math.PI) / 180; return `${(32 + 28 * Math.cos(t)).toFixed(2)} ${(32 + 28 * Math.sin(t)).toFixed(2)}`; }; return `<path class="sk-arc" d="M${p(i * 60 + 4)}A28 28 0 0 1 ${p(i * 60 + 56)}" stroke="${SIX[i]![1]}"/>`; };
  return `<svg viewBox="0 0 64 64" class="sk-d">${DEF}${SIX.map((_, i) => arc(i)).join("")}<g class="sk-hand"><path class="sk-tail" d="M17.7 7.9A28 28 0 0 1 32 4"/><circle class="sk-ball" cx="32" cy="4" r="4.4"/></g><g transform="translate(16.6 14.6) scale(.48)">${A}</g></svg>`;
}

/** The weather beside the city: a fixed small drawing for each of the six weathers, moved only by the style sheet. */
export function WX(kind: string, dark: boolean) {
  const cloud = '<path class="w-c" d="M5 12.5h7a2.8 2.8 0 0 0 .3-5.6A4 4 0 0 0 4.7 8 2.3 2.3 0 0 0 5 12.5Z" fill="#c9d8ee"/>';
  const drops = '<path class="w-r" d="M6 13.2l-.7 2M9 13.2l-.7 2M12 13.2l-.7 2" stroke="#8fc0ff" stroke-width="1.3" stroke-linecap="round"/>';
  const art: Record<string, string> = {
    clear: dark ? '<path class="w-m" d="M11.6 10.6A5 5 0 0 1 6.4 3.4a5.4 5.4 0 1 0 5.2 7.2Z" fill="#dbe8ff"/><circle class="w-s" cx="12.4" cy="4" r=".9" fill="#fff"/>' : '<g class="w-u"><circle cx="8.5" cy="8.5" r="3.2" fill="#ffc861"/><path d="M8.5 2v1.7M8.5 13.3v1.7M2 8.5h1.7M13.3 8.5H15M3.9 3.9l1.2 1.2M11.9 11.9l1.2 1.2M3.9 13.1l1.2-1.2M11.9 5.1l1.2-1.2" stroke="#ffc861" stroke-width="1.3" stroke-linecap="round"/></g>',
    cloud,
    mist: '<path class="w-f" d="M2.5 6h10M4.5 9h10M2.5 12h9" stroke="#c9d8ee" stroke-width="1.5" stroke-linecap="round"/>',
    rain: cloud + drops,
    storm: cloud + '<path class="w-z" d="M9.2 10.5l-2 3h2l-1 2.8 3-3.7h-2l1.2-2.1Z" fill="#ffd36b"/>',
    snow: cloud + '<path class="w-r" d="M6 14.3v.01M9 15v.01M12 14.3v.01" stroke="#fff" stroke-width="1.7" stroke-linecap="round"/>',
  };
  return `<svg viewBox="0 0 17 17" aria-hidden="true" fill="none">${art[kind] ?? ""}</svg>`;
}

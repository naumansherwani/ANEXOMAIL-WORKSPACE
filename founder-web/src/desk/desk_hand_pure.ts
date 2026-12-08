// Hub only (his 8 Dec 2026 order, with his photo of "Look up plan"): (1) the HAND cursor on everything that can be pressed,
// (2) the founder colours on the main buttons. The colours are copied from the founder Dual-OS Command Bridge button (.cc-go in
// command_center.css: navy gradient, pale border, soft blue glow); founder files are only READ, never imported or edited.
// Specificity `.dsk X` beats every component style block, whatever order the blocks sit in.
const MAIN = [".dbx-btn", ".dbr-btn", ".drf-btn", ".dco-btn", ".des-btn", ".drb-btn", ".dpl-go", ".dkv-btn", ".dkl-btn"];
const SIDE = [".dcp-act", ".dst-btn", ".des-pb", ".dsk-out", ".dcu-back", ".dbr-chip", ".drf-chip"];
const PRESS = ["button", "a[href]", "select", "summary", "label[for]", "[role=button]", "[role=tab]", "[role=menuitem]", "[role=option]", "input[type=checkbox]", "input[type=radio]", "input[type=submit]", "input[type=file]", ".dcc-card", ".dsk-nav", ".dsk-av"];
const on = (l: string[], s = "") => l.map((c) => `.dsk ${c}${s}`).join(",");
export const HAND_CSS = `
${on(PRESS)}{cursor:pointer}
${on(PRESS, ":disabled")},${on(PRESS, "[aria-disabled=true]")}{cursor:not-allowed}
${on(MAIN)}{border:1px solid oklch(0.80 0.012 252);color:oklch(0.975 0.004 250);background:linear-gradient(135deg,oklch(0.50 0.098 258),oklch(0.295 0.066 258));box-shadow:inset 0 1px 0 rgba(245,248,251,.16),0 0 8px rgba(74,118,196,.18);transition:filter .15s ease}
${on(MAIN, ":hover:not(:disabled)")}{filter:brightness(1.12)}
${on(MAIN, ":disabled")}{opacity:.5}
${on(SIDE)}{border-color:oklch(0.80 0.012 252 / .45);box-shadow:0 0 8px rgba(74,118,196,.12)}
${on(SIDE, ":hover:not(:disabled)")}{border-color:oklch(0.80 0.012 252 / .8)}
`;
export const HAND_MAIN = MAIN;

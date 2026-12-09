// HIS 9 DEC 2026 23:15 WORD: Bridge Setup Wizard and Security Vault get the SAME cinematic text colours as the Settings page (Settings title text E8EEF9 to 8FB8FF, the colour line under the title, the glass box with the light that runs along its top). Hub palette only: navy, blue, violet, platinum. No green. Words, layout and every door are untouched; this is colour and light only.
// The light has the SAME switch as the Settings page light (Settings > Appearance > Settings page light, key appearance.setlight, html[data-hub-setlight="on"]); with it off, or with reduced motion, everything stands still and the colours stay.
// The rules are scoped by the page title (aria-label of the page section) so no other page changes. Rust WASM kernel, doors and signatures are not touched.
export const CINEMATIC_PAGES: readonly string[] = ["Bridge Setup Wizard", "Security Vault"];
const P = (tail: string): string => CINEMATIC_PAGES.map((t) => `.dcp[aria-label="${t}"] ${tail}`).join(",");
const PL = (tail: string): string => CINEMATIC_PAGES.map((t) => `html[data-hub-setlight="on"] .dcp[aria-label="${t}"] ${tail}`).join(",");
export const CINEMATIC_CSS = `
@keyframes dcintrail{from{background-position:-20% 0}to{background-position:120% 0}}@keyframes dcinline{from{background-position:0 0}to{background-position:200% 0}}
${P(".dcp-title")}{background:linear-gradient(90deg,#E8EEF9,#8FB8FF);-webkit-background-clip:text;background-clip:text;color:transparent;width:fit-content;position:relative;padding-bottom:10px}
${P(".dcp-title::after")}{content:"";position:absolute;left:0;right:0;bottom:0;height:2px;border-radius:2px;background:linear-gradient(90deg,transparent,#8FB8FF,#a78bfa,#4a76c4,transparent);background-size:200% 100%;box-shadow:0 0 10px rgba(143,184,255,.55)}
${PL(".dcp-title::after")}{animation:dcinline 7s linear infinite}
${P(".dkl-box")}{position:relative;overflow:hidden;background:linear-gradient(180deg,rgba(14,26,58,.72),rgba(8,16,38,.66));backdrop-filter:blur(16px);-webkit-backdrop-filter:blur(16px);box-shadow:0 24px 60px rgba(2,6,16,.45),inset 0 1px 0 rgba(255,255,255,.08)}
${P(".dkl-box h3")}{color:#8FB8FF}
${P(".dkl-box p")}{color:#E8EEF9}
${PL(".dkl-box::before")}{content:"";position:absolute;left:0;top:0;width:100%;height:2px;pointer-events:none;background:linear-gradient(90deg,transparent,#2c4f93,#8FB8FF,#eaf2ff,#8FB8FF,#2c4f93,transparent);background-size:40% 100%;background-repeat:no-repeat;opacity:.9;animation:dcintrail 5s ease-in-out infinite alternate}
@media (prefers-reduced-motion:reduce){html .dcp-title::after,html .dkl-box::before{animation:none!important}}
html[data-hub-reduce="on"] .dcp-title::after,html[data-hub-reduce="on"] .dkl-box::before{animation:none}
`;

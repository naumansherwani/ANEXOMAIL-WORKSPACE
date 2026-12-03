// Own switches for single moving parts (his word 4 Dec 2026: the text box light and the moving A logo are kept APART from Settings > Appearance > Animations, each with its own setting; from now on every such part gets its own).
// Per device (localStorage), default ON. The page reads the attribute on <html>: data-notelight / data-alogo = "on" | "off".
export type OwnPart = "notelight" | "alogo";
export const OWN_PARTS: readonly { part: OwnPart; title: string; text: string }[] = [
  { part: "notelight", title: "Text box light", text: "The light that goes round a text box by itself while the cursor is on it. It stops while you type. Animations does not change it. This device only." },
  { part: "alogo", title: "Moving A logo", text: "The A that comes out and moves on send buttons. Animations does not change it. This device only." },
];
const key = (p: OwnPart) => `own.${p}.off`;
export const ownOff = (p: OwnPart): boolean => { try { return window.localStorage.getItem(key(p)) === "1"; } catch { return false; } };
export const applyOwn = (): void => { for (const { part } of OWN_PARTS) { try { document.documentElement.setAttribute(`data-${part}`, ownOff(part) ? "off" : "on"); } catch { /* no document: nothing to apply */ } } };
export const setOwnOff = (p: OwnPart, v: boolean): void => { try { if (v) window.localStorage.setItem(key(p), "1"); else window.localStorage.removeItem(key(p)); } catch { /* private window: applies now, does not persist */ } applyOwn(); try { window.dispatchEvent(new Event("own-motion-change")); } catch { /* ignore */ } };
applyOwn();

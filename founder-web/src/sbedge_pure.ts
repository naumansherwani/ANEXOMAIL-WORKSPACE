// Sidebar edge light: per-device switch (localStorage, default ON). Off = the edge stays still.
const KEY_OFF = "sbedge.off";
export const sbEdgeOff = (): boolean => { try { return window.localStorage.getItem(KEY_OFF) === "1"; } catch { return false; } };
export const applySbEdge = (): void => { try { document.documentElement.setAttribute("data-sbedge", sbEdgeOff() ? "off" : "on"); } catch { /* no document: nothing to apply */ } };
export const setSbEdgeOff = (v: boolean): void => { try { if (v) window.localStorage.setItem(KEY_OFF, "1"); else window.localStorage.removeItem(KEY_OFF); } catch { /* private window: the switch applies now but does not persist */ } applySbEdge(); try { window.dispatchEvent(new Event("sbedge-change")); } catch { /* ignore */ } };
applySbEdge();

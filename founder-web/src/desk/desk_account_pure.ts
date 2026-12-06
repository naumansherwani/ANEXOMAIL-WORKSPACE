// HUB Settings > Appearance, per device (his 6 Dec 2026 word): the Command Head account button has two looks (Glass crest, Seal), a soft light that can be switched on or off and its own speed.
// Own-settings law: these three are APART from every other animation setting. The light only fades (opacity), so it stays smooth on a screen that draws few pictures a second.
// Per device (localStorage), read by the page through attributes on <html>: data-hub-look, data-hub-light, data-hub-spd. No server, no SQL.
export type AccountLook = "glass" | "seal";
export type LightSpeed = "slow" | "medium" | "fast" | "max";
export const LOOKS: readonly { value: AccountLook; label: string }[] = [{ value: "glass", label: "Glass crest" }, { value: "seal", label: "Seal" }];
export const SPEEDS: readonly { value: LightSpeed; label: string }[] = [{ value: "slow", label: "Slow" }, { value: "medium", label: "Medium" }, { value: "fast", label: "Fast" }, { value: "max", label: "Max" }];
/** Same factors as the founder side (Slow 2, Medium 1.25, Fast .85, Max .6) of one 5 second breath. */
export const BREATH_S = 5;
export const FACTOR: Record<LightSpeed, number> = { slow: 2, medium: 1.25, fast: 0.85, max: 0.6 };
export const breathSeconds = (s: LightSpeed): number => Math.round(BREATH_S * FACTOR[s] * 100) / 100;
export const DEFAULTS = { look: "glass" as AccountLook, light: true, speed: "medium" as LightSpeed };
const K = { look: "hub.account.look", light: "hub.account.light.off", speed: "hub.account.light.speed" };
const get = (k: string): string | null => { try { return window.localStorage.getItem(k); } catch { return null; } };
const put = (k: string, v: string | null): void => { try { if (v === null) window.localStorage.removeItem(k); else window.localStorage.setItem(k, v); } catch { /* private window: applies now, does not persist */ } };
export const readLook = (): AccountLook => (get(K.look) === "seal" ? "seal" : "glass");
export const readLight = (): boolean => get(K.light) !== "1";
export const readSpeed = (): LightSpeed => { const v = get(K.speed); return SPEEDS.some((s) => s.value === v) ? (v as LightSpeed) : DEFAULTS.speed; };
export const applyAccount = (): void => { try { const h = document.documentElement; h.setAttribute("data-hub-look", readLook()); h.setAttribute("data-hub-light", readLight() ? "on" : "off"); h.setAttribute("data-hub-spd", readSpeed()); } catch { /* no document */ } };
const tell = () => { applyAccount(); try { window.dispatchEvent(new Event("hub-account-change")); } catch { /* ignore */ } };
export const setLook = (v: AccountLook): void => { put(K.look, v === "seal" ? "seal" : null); tell(); };
export const setLight = (on: boolean): void => { put(K.light, on ? null : "1"); tell(); };
export const setSpeed = (v: LightSpeed): void => { put(K.speed, v === DEFAULTS.speed ? null : v); tell(); };
applyAccount();

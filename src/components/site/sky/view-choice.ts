/**
 * What a visitor chose for the look of the public pages (his 31 Dec 2026 05:20 and 05:33 words). A visitor has no account, so the choice stays in this
 * browser; with "Remember" off it lasts for this visit only. "auto" follows the hour and the live weather of the visitor. A damaged value falls back to automatic.
 */
export type ViewChoice = {
  look: "rings" | "day" | "a" | "simple";
  light: "auto" | "morn" | "noon" | "eve" | "night";
  weather: "auto" | "clear" | "cloud" | "mist" | "rain" | "storm" | "snow";
  train: "red" | "blue" | "none";
  time: "auto" | "12" | "24";
  snow: boolean;
  /** flakes in the air: "auto" = when it snows, at night and on New Year's Day; "on" = in any weather; "off" = never, whatever the weather (his 1 Jan 2027 01:47 word) */
  fall: "auto" | "on" | "off";
  remember: boolean;
};
export const AUTO_VIEW: ViewChoice = { look: "rings", light: "auto", weather: "auto", train: "red", time: "auto", snow: true, fall: "auto", remember: true };
export const VIEW_KEY = "anx.clock";
export const VIEW_EVENT = "anx-view";
type Row = { key: "look" | "light" | "weather" | "train" | "time"; name: string; scene?: true; options: [string, string][] };
export const VIEW_ROWS: Row[] = [
  { key: "look", name: "Clock", options: [["rings", "Six rings"], ["day", "Day line"], ["a", "A of light"], ["simple", "Simple"]] },
  { key: "light", name: "Light", scene: true, options: [["auto", "Now"], ["morn", "Morning"], ["noon", "Noon"], ["eve", "Evening"], ["night", "Night"]] },
  { key: "weather", name: "Weather", options: [["auto", "Live"], ["clear", "Clear"], ["cloud", "Clouds"], ["mist", "Mist"], ["rain", "Rain"], ["storm", "Storm"], ["snow", "Snow"]] },
  { key: "train", name: "Train", scene: true, options: [["red", "Red"], ["blue", "Anexomail blue"], ["none", "None"]] },
  { key: "time", name: "Time", options: [["auto", "Auto"], ["12", "12 hour"], ["24", "24 hour"]] },
];

/** Only known words come through; everything else is the automatic value. */
export function cleanView(raw: unknown): ViewChoice {
  const v = (raw && typeof raw === "object" ? raw : {}) as Record<string, unknown>;
  const o: Record<string, unknown> = { ...AUTO_VIEW };
  for (const r of VIEW_ROWS) if (r.options.some((x) => x[0] === v[r.key])) o[r.key] = v[r.key];
  if (v.fall === "on" || v.fall === "off") o.fall = v.fall;
  else if (v.flakes === true) o.fall = "on"; // written before 1 Jan 2027
  for (const k of ["snow", "remember"]) if (typeof v[k] === "boolean") o[k] = v[k];
  return o as ViewChoice;
}

let now: ViewChoice | null = null;
export function readView(): ViewChoice {
  if (now) return now;
  try {
    now = cleanView(JSON.parse(localStorage.getItem(VIEW_KEY) || "{}"));
  } catch {
    now = { ...AUTO_VIEW };
  }
  return now;
}
export function saveView(v: ViewChoice): void {
  now = cleanView(v);
  try {
    if (now.remember) localStorage.setItem(VIEW_KEY, JSON.stringify(now));
    else localStorage.removeItem(VIEW_KEY);
  } catch {
    /* the choice lives for this visit */
  }
  window.dispatchEvent(new CustomEvent(VIEW_EVENT));
}

import { useEffect, useState, type CSSProperties } from "react";

import { MAX_SKIN_ATTR, isMaxSkin } from "@/lib/max-skin-pure";

/**
 * The ONE switch of Business Max (his 24 Dec 2026 05:01 word: "sab jaga pe ek jaise toggle ... toggle ke codes copy
 * kero, demo v4 ek ek code match kero"). Every value is the approved demo v4 `.sw` rule, word for word:
 *   .sw{width:48px;height:28px;border-radius:999px;border:1px solid var(--line);background:#132648;position:relative}
 *   .sw::after{top:3px;left:3px;width:20px;height:20px;border-radius:50%;background:var(--mute);transition:.2s}
 *   .sw[aria-checked=true]{background:var(--pri)}  .sw[aria-checked=true]::after{left:23px;background:#fff}
 * The knob is placed with an explicit `left` inside the track, so it can never stick out of the track or the card
 * (the fault of the first page: a knob with no `left` sat at its centred static place plus the shift).
 * Inline styles only, so the switch looks the same on every Max page whatever classes are around it.
 */
export const MAX_SWITCH = {
  width: 48,
  height: 28,
  knob: 20,
  inset: 3,
  onLeft: 23,
  line: "rgba(156,203,255,.18)",
  offTrack: "#132648",
  onTrack: "#2F6FD0",
  offKnob: "#A9BAD6",
  onKnob: "#fff",
} as const;

export function maxSwitchStyles(on: boolean): { track: CSSProperties; knob: CSSProperties } {
  const s = MAX_SWITCH;
  return {
    track: {
      position: "relative",
      flex: "none",
      boxSizing: "border-box",
      width: s.width,
      height: s.height,
      minWidth: s.width,
      minHeight: s.height,
      padding: 0,
      borderRadius: 999,
      border: `1px solid ${s.line}`,
      background: on ? s.onTrack : s.offTrack,
      transition: "background-color .2s",
    },
    knob: {
      position: "absolute",
      top: s.inset,
      left: on ? s.onLeft : s.inset,
      width: s.knob,
      height: s.knob,
      borderRadius: "50%",
      background: on ? s.onKnob : s.offKnob,
      transition: "left .2s, background-color .2s",
      pointerEvents: "none",
    },
  };
}

export function MaxSwitch({
  on,
  onChange,
  label,
  disabled,
}: {
  on: boolean;
  onChange: (v: boolean) => void;
  label: string;
  disabled?: boolean;
}) {
  const st = maxSwitchStyles(on);
  return (
    <button
      type="button"
      role="switch"
      aria-checked={on}
      aria-label={label}
      disabled={disabled}
      data-ax-max-switch=""
      onClick={() => onChange(!on)}
      className="ax-focus disabled:cursor-not-allowed disabled:opacity-50"
      style={st.track}
    >
      <span aria-hidden="true" style={st.knob} />
    </button>
  );
}

/** True while the page wears the Business Max look (MaxSkin sets the body attribute only for the Max plan). */
export function useMaxSkin(): boolean {
  const [on, setOn] = useState(false);
  useEffect(() => {
    if (typeof document === "undefined") return;
    const check = () => setOn(isMaxSkin(document.body.getAttribute(MAX_SKIN_ATTR)));
    check();
    const mo = new MutationObserver(check);
    mo.observe(document.body, { attributes: true, attributeFilter: [MAX_SKIN_ATTR] });
    return () => mo.disconnect();
  }, []);
  return on;
}

/**
 * The Max switch drawn inside a control that is itself the button (a whole row that toggles). Look only,
 * aria-hidden; the row keeps its own role="switch" and aria-checked (O-87, his 24 Dec 2026 05:30 word).
 */
export function MaxSwitchTrack({ on }: { on: boolean }) {
  const st = maxSwitchStyles(on);
  return (
    <span aria-hidden="true" data-ax-max-switch="" style={st.track}>
      <span style={st.knob} />
    </span>
  );
}

// The A of the Sign in button on every send button (his word 4 Dec 2026: exactly as on the sign-in page, wherever something is being sent).
// Put class "sa-hover" on the button and <SendA busy={busy} /> before its words: at rest the A is hidden; with the mouse or the keyboard on the button it comes out on the side and sways;
// while sending it stays out and pulses. Same sizes and timings as the sign-in rules (ax-a-hover, ax-a-sway, ax-a-pulse). Nothing sweeps across the button. One code for every screen.
import { LogoMark } from "./Brand";
import "./send_a.css";

export function SendA({ busy = false, onLight = false }: { busy?: boolean; onLight?: boolean }) {
  return <span className={"sa-slot" + (onLight ? " sa-onlight" : "")} data-busy={busy ? "" : undefined} role={busy ? "status" : undefined} aria-label={busy ? "Sending" : undefined} aria-hidden={busy ? undefined : true}><LogoMark size={16} /></span>;
}

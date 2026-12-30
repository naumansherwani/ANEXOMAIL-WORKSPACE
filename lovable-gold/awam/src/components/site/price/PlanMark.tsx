import { useId } from "react";

/**
 * The original Anexomail A for a price card: the same planes and the same route line; each package only pours its own colour into the heart.
 * Premium keeps its copper; only Business Max wears the original A whole. (his 30 Dec 2026 23:43 and 23:55 words: on the price cards only, never on a dashboard)
 */
const COLOURS: Record<string, string[]> = {
  basic: ["oklch(0.50 0.098 258)", "oklch(0.295 0.066 258)", "#C9B8FF", "#7C5CF0", "oklch(0.975 0.004 250)", "oklch(0.60 0.016 253)"],
  pro: ["oklch(0.50 0.098 258)", "oklch(0.295 0.066 258)", "#9FD3FF", "#1F7BFF", "oklch(0.975 0.004 250)", "oklch(0.60 0.016 253)"],
  business: ["#2C4F93", "#14264F", "#FFB95E", "#C06A14", "#FFE3BF", "#FFAA46"],
  business_pro: ["oklch(0.50 0.098 258)", "oklch(0.295 0.066 258)", "#FFE3B8", "#FF9A6B", "oklch(0.975 0.004 250)", "oklch(0.60 0.016 253)"],
  business_premium: ["#D98950", "#5E2F19", "#F0B98E", "#8A4A26", "#F9DEC9", "#CF7A45"],
};
const ORIGINAL = ["oklch(0.50 0.098 258)", "oklch(0.295 0.066 258)", "oklch(0.375 0.080 258)", "oklch(0.245 0.052 258)", "oklch(0.975 0.004 250)", "oklch(0.60 0.016 253)"];

export function PlanMark({ plan }: { plan?: string }) {
  const id = `pm${useId().replace(/[^a-zA-Z0-9]/g, "")}`;
  const [a1, a2, b1, b2, e1, e2] = (plan && COLOURS[plan]) || ORIGINAL;
  const flow = (k: string, x1: number, y1: number, x2: number, y2: number, from?: string, to?: string) => (
    <linearGradient id={id + k} gradientUnits="userSpaceOnUse" x1={x1} y1={y1} x2={x2} y2={y2}>
      <stop stopColor={from} />
      <stop offset="1" stopColor={to} />
    </linearGradient>
  );
  return (
    <svg viewBox="0 0 64 64" aria-hidden="true">
      <defs>
        {flow("a", 12, 4, 54, 60, a1, a2)}
        {flow("b", 20, 18, 46, 46, b1, b2)}
        {flow("e", 4, 4, 60, 60, e1, e2)}
      </defs>
      <path d="M32 4 L61 59 L45.5 59 L32 32 L18.5 59 L3 59 Z" fill={`url(#${id}a)`} stroke={`url(#${id}e)`} strokeWidth="1.6" />
      <path d="M32 19 L43 41 L21 41 Z" fill={`url(#${id}b)`} stroke={`url(#${id}e)`} strokeWidth="1.3" />
      <path d="M9 52 L56 33" stroke={`url(#${id}e)`} strokeWidth="1.1" strokeLinecap="round" />
      <g fill={e1}>
        <circle cx="15" cy="49.6" r="2.4" />
        <circle cx="32" cy="42.7" r="2.4" />
        <circle cx="50" cy="35.4" r="2.4" />
      </g>
    </svg>
  );
}

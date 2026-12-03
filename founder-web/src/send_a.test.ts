import { describe, expect, test } from "bun:test";
import { readFileSync } from "node:fs";
const R = (f: string) => readFileSync(new URL(f, import.meta.url), "utf8");
describe("the A of the Sign in button on send buttons (his word 4 Dec 2026)", () => {
  test("same sizes and timings as the sign-in page rules", () => {
    const css = R("./send_a.css"), awam = R("./signin/awam.css");
    for (const w of ["rotateY(-18deg)", "rotateY(18deg) translateY(-1.5px)", "brightness(1.9)"]) { expect(css).toContain(w); expect(awam).toContain(w); }
    expect(css).toContain("sa-sway 1.8s ease-in-out infinite"); expect(awam).toContain("ax-a-sway 1.8s ease-in-out infinite");   // same speed as the sign-in A at every Animations level
    expect(css).toContain("sa-pulse 1.1s ease-in-out infinite"); expect(awam).toContain("ax-a-pulse 1.1s ease-in-out infinite");
    expect(css).toContain('html[data-motion="none"] .sa-hover .sa-slot svg{animation:none!important}');
  });
  test("the Command Center send button is the navy of the A logo with a very light glow, and carries the A; the mail send button carries the A too", () => {
    const cc = R("./command_center.css"); expect(cc).toContain("linear-gradient(135deg,oklch(0.50 0.098 258),oklch(0.295 0.066 258))"); expect(cc).toContain("0 0 8px rgba(74,118,196,.18)"); expect(cc).not.toMatch(/\.cc-go\{[^}]*#5eead4/);
    expect(R("./CommandCenter.tsx")).toContain('<SendA busy={busy} />{busy ? "Sending…" : "Send to Command Center"}');
    expect(R("./MailCompose.tsx")).toContain('className="mx-btn sa-hover sa-navy" disabled={busy}><SendA busy={busy} />');
    expect(R("./MailBox.tsx")).toContain('className="mbx-new mbx-glow idle sa-navy"'); expect(R("./MailBox.tsx")).toContain('import "./send_a.css"');
    // the same colours as Send to Command Center, and the same under the mouse
    expect(R("./send_a.css")).toContain("button.sa-navy.sa-navy,button.sa-navy.sa-navy:hover,.mbx-compose .mc footer button.sa-navy.sa-navy,.mbx-compose .mc footer button.sa-navy.sa-navy:hover{color:oklch(0.975 0.004 250);background:linear-gradient(135deg,oklch(0.50 0.098 258),oklch(0.295 0.066 258));border:1px solid oklch(0.80 0.012 252)");
    expect(R("./SendA.tsx")).toContain("LogoMark");
  });
});

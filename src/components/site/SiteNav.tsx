import { Link } from "@tanstack/react-router";
import { Menu, X } from "lucide-react";
import { useState } from "react";

import { COMING_SOON } from "@/lib/coming-soon-pure";
import { useLocale } from "@/lib/i18n";
import type { LocaleKey } from "@/lib/locales";

import { BrandMark } from "./BrandMark";
import { LanguagePicker } from "./LanguagePicker";
import { SkyClock } from "./sky/SkyClock";

const links: {
  key: LocaleKey;
  to: "/app" | "/about" | "/security" | "/ownership" | "/plans" | "/move-in" | "/anexochat";
  /** Managed Move-In and ANEXOChat are parked until after the launch (his 21 Dec 2026 22:42 word). */
  soon?: boolean;
}[] = [
  // His order, 31 Dec 2026 00:19: About, Workspace, Security, Ownership, Pricing.
  { key: "about", to: "/about" },
  { key: "workspace", to: "/app" },
  { key: "security", to: "/security" },
  { key: "ownership", to: "/ownership" },
  { key: "pricing", to: "/plans" },
  { key: "migration", to: "/move-in", soon: true },
  { key: "chat", to: "/anexochat", soon: true },
];

// His 22 Dec 2026 06:02 word (live Chrome look): the top menu with its three
// "Coming soon" chips needs about 1,400 px, more than the 78rem page column, so it
// spilled sideways on every computer. The full menu shows from 1536 px in a wider
// header column; below that the menu button opens the same list (chips included).
export function SiteNav() {
  const [open, setOpen] = useState(false);
  const { t } = useLocale();

  return (
    <header className="sticky top-0 z-50 border-b border-border/60 bg-background/80 backdrop-blur-xl">
      <nav className="ax-container flex h-20 items-center gap-4 min-[1536px]:max-[1720px]:gap-3 2xl:max-w-[96rem]!">
        <Link to="/" className="shrink-0">
          <BrandMark home={false} />
        </Link>

        <div className="mx-auto hidden items-center gap-4 2xl:flex min-[1536px]:max-[1720px]:gap-3">
          {links.map((l) => l.soon ? (
            <span
              key={l.to}
              aria-disabled="true"
              title={COMING_SOON}
              data-coming-soon
              className="cursor-not-allowed select-none py-1 text-sm font-medium whitespace-nowrap text-muted-foreground/55"
            >
              {t(l.key)}
              <span className="ml-1.5 rounded-full border border-border px-1.5 align-middle text-[9px] font-semibold">{COMING_SOON}</span>
            </span>
          ) : (
            <Link
              key={l.to}
              to={l.to}
              activeProps={{
                className: "ax-platinum-text after:scale-x-100 after:opacity-100",
                "aria-current": "page",
              }}
              className="relative py-1 text-sm font-medium whitespace-nowrap text-muted-foreground transition-colors after:pointer-events-none after:absolute after:-bottom-0.5 after:left-0 after:h-[2px] after:w-full after:origin-left after:scale-x-0 after:rounded-full after:bg-primary after:opacity-0 after:transition-transform after:duration-200 hover:text-foreground hover:after:scale-x-100 hover:after:opacity-60"
            >
              {t(l.key)}
            </Link>
          ))}
          <span
            aria-disabled="true"
            title={COMING_SOON}
            data-coming-soon
            className="cursor-not-allowed select-none py-1 text-sm font-medium whitespace-nowrap text-muted-foreground/55"
          >
            {t("ai")}
            <span className="ml-1.5 rounded-full border border-border px-1.5 align-middle text-[9px] font-semibold">{COMING_SOON}</span>
          </span>
        </div>

        <div className="hidden shrink-0 items-center gap-2 2xl:flex">
          <LanguagePicker />
          <Link
            to="/auth"
            className="ax-focus rounded-full px-4 py-2.5 text-sm font-semibold whitespace-nowrap text-muted-foreground transition-colors hover:text-foreground"
          >
            {t("signIn")}
          </Link>
          <Link
            to="/plans"
            className="rounded-full bg-primary px-5 py-2.5 text-sm font-semibold whitespace-nowrap text-primary-foreground shadow-elev-1 transition-colors duration-200 hover:bg-primary/85"
          >
            {t("getStarted")}
          </Link>
        </div>

        <SkyClock />

        <button
          type="button"
          aria-label="Toggle menu"
          onClick={() => setOpen((v) => !v)}
          className="ax-focus ax-tap flex size-9 items-center justify-center rounded-xl border border-border text-foreground 2xl:hidden"
        >
          {open ? <X className="size-4" /> : <Menu className="size-4" />}
        </button>
      </nav>

      {open && (
        <div className="border-t border-border bg-card 2xl:hidden">
          <div className="ax-container flex flex-col gap-1 py-4">
            {links.map((l) => l.soon ? (
              <span
                key={l.to}
                aria-disabled="true"
                title={COMING_SOON}
                data-coming-soon
                className="ax-tap flex cursor-not-allowed select-none items-center justify-between rounded-lg px-2 py-2.5 text-sm font-medium text-muted-foreground/55"
              >
                {t(l.key)}
                <span className="rounded-full border border-border px-2 text-[10px] font-semibold">{COMING_SOON}</span>
              </span>
            ) : (
              <Link
                key={l.to}
                to={l.to}
                onClick={() => setOpen(false)}
                activeProps={{
                  className: "border-l-2 border-primary bg-surface-2 text-foreground",
                  "aria-current": "page",
                }}
                className="ax-tap flex items-center rounded-lg px-2 py-2.5 text-sm font-medium text-muted-foreground hover:bg-surface-2 hover:text-foreground"
              >
                {t(l.key)}
              </Link>
            ))}

            <span
              aria-disabled="true"
              title={COMING_SOON}
              data-coming-soon
              className="ax-tap flex cursor-not-allowed select-none items-center justify-between rounded-lg px-2 py-2.5 text-sm font-medium text-muted-foreground/55"
            >
              {t("ai")}
              <span className="rounded-full border border-border px-2 text-[10px] font-semibold">{COMING_SOON}</span>
            </span>
            <div className="px-2 py-2">
              <LanguagePicker />
            </div>
            <Link
              to="/auth"
              onClick={() => setOpen(false)}
              className="ax-tap flex items-center rounded-lg px-2 py-2.5 text-sm font-semibold text-foreground hover:bg-surface-2"
            >
              {t("signIn")}
            </Link>
            <Link
              to="/plans"
              onClick={() => setOpen(false)}
              className="ax-tap mt-2 flex items-center justify-center rounded-full bg-primary px-4 py-2.5 text-center text-sm font-semibold text-primary-foreground"
            >
              {t("getStarted")}
            </Link>
          </div>
        </div>
      )}
    </header>
  );
}

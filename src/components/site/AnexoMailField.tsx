import { Label } from "@/components/ui/label";
import { useRef } from "react";

import { ANEXOMAIL_DOMAIN, anexomailAddress, anexomailLocalPart, signInBoxIsCompany, signInBoxText, signInName } from "@/lib/anexomail-address";

/**
 * ANEXOMAIL identity: user types only the name. @anexomail.com is printed,
 * locked, mandatory. Typed letters are dark on a light field.
 * S5 TWO-ID (15 Dec 2026): on the sign-in form only (allowCompany) the printed suffix stays the default but can be replaced by a company domain.
 */
export function AnexoMailField({
  id = "email",
  label = "Email",
  value,
  onChange,
  autoComplete = "username",
  autoFocus = false,
  required = true,
  allowCompany = false,
}: {
  id?: string;
  label?: string | null;
  value: string;
  onChange: (local: string) => void;
  autoComplete?: string;
  autoFocus?: boolean;
  required?: boolean;
  /** S5 TWO-ID (sign-in only): @anexomail.com stays printed by default, but the person may type a whole company address instead
   *  (typing @ or pressing the printed suffix removes it; a complete @anexomail.com address brings it back). The server decides who may. */
  allowCompany?: boolean;
}) {
  const inputRef = useRef<HTMLInputElement>(null);
  const company = allowCompany && signInBoxIsCompany(value);
  const local = allowCompany ? signInBoxText(value) : anexomailLocalPart(value);
  const name = signInName(local);
  const mailbox = allowCompany ? (name.kind === "company" || name.kind === "anexomail" ? name.address : "") : anexomailAddress(local);

  return (
    <div className="space-y-1.5">
      {label ? (
        <Label htmlFor={id} className="text-[13px] font-semibold text-foreground">
          {label}
        </Label>
      ) : null}
      <input type="hidden" name="email" value={mailbox} autoComplete={autoComplete} readOnly />
      <div className="flex h-10 overflow-hidden rounded-md border border-border bg-[#F9FAFB] ring-offset-background focus-within:ring-1 focus-within:ring-ring">
        <input
          id={id}
          type="text"
          inputMode="email"
          autoCapitalize="none"
          autoCorrect="off"
          spellCheck={false}
          autoFocus={autoFocus}
          required={required}
          autoComplete={autoComplete}
          ref={inputRef}
          value={local}
          placeholder="yourname"
          aria-label={company ? `${label || "Email"} (your company address)` : `${label || "Email"} (anexomail.com is already set)`}
          onChange={(e) => onChange(allowCompany ? signInBoxText(e.target.value) : anexomailLocalPart(e.target.value))}
          className="w-0 min-w-0 flex-1 bg-transparent px-3 text-[15px] font-semibold text-[#0B1220] outline-none placeholder:font-normal placeholder:text-[#6B7280]"
        />
        {company ? null : allowCompany ? (
          <button
            type="button"
            tabIndex={-1}
            title="Use your company address instead"
            aria-label="Use your company address instead of anexomail.com"
            data-ax-suffix
            onClick={() => {
              onChange(`${signInBoxText(value)}@`);
              inputRef.current?.focus();
            }}
            className="flex shrink-0 cursor-text items-center border-l border-[#E5E7EB] bg-[#E5E7EB] px-3 text-[15px] font-semibold text-[#0B1220] select-none"
          >
            @{ANEXOMAIL_DOMAIN}
          </button>
        ) : (
          <span
            aria-hidden
            className="flex shrink-0 items-center border-l border-[#E5E7EB] bg-[#E5E7EB] px-3 text-[15px] font-semibold text-[#0B1220] select-none"
          >
            @{ANEXOMAIL_DOMAIN}
          </span>
        )}
      </div>
    </div>
  );
}

import { Link } from "@tanstack/react-router";
import { POLICY_HASH, POLICY_PATH } from "@/lib/policy-return";

/** His 14 Dec word: the last line of every plan card. `from` is the page the card sits on. */
export function PolicyGuidanceLink({ from, className = "" }: { from: string; className?: string }) {
  return (
    <p className={`text-center text-[12px] leading-relaxed text-muted-foreground ${className}`}>
      For further guidance, please visit our{" "}
      <Link
        to={POLICY_PATH}
        search={{ from }}
        hash={POLICY_HASH}
        className="inline-flex min-h-6 items-center font-semibold text-foreground underline underline-offset-2"
        data-ax-policy-link={from}
      >
        policy page
      </Link>
    </p>
  );
}

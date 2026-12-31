import { useRouter } from "@tanstack/react-router";
import { ArrowLeft } from "lucide-react";

/** The way back to the page the visitor came from; when he came straight here, to the front page (his 31 Dec 2026 22:05 word). */
export function BackLink({ className }: { className?: string }) {
  const router = useRouter();
  return (
    <a
      href="/"
      onClick={(e) => {
        e.preventDefault();
        if (router.history.canGoBack()) router.history.back();
        else void router.navigate({ to: "/" });
      }}
      className={`mb-8 inline-flex min-h-11 items-center gap-2 rounded-xl border border-border px-4 text-sm font-semibold text-foreground transition-colors hover:bg-muted ${className ?? ""}`}
    >
      <ArrowLeft className="size-4" aria-hidden="true" />
      Back
    </a>
  );
}

// The monthly transfer meter (SQL E245, Rust meterx dashboard.transfer): the caller's company, this month, read through the signed dashboard area
// (WebTransport first, signed HTTP/3 fallback, the browser kernel checks Ed25519 AND ML-DSA-65 plus the HMAC and the SHA-512 seal before a number is shown).
// Every package (the pool comes from his table). Nothing is blocked or billed; at 70, 85 and 100 percent the line says so in plain words; at 100 percent large downloads go slower (K11.6 S5).
import { useQuery } from "@tanstack/react-query";
import { rpc } from "@/lib/rpc";

export type TransferLevel = "ok" | "70" | "85" | "100" | "unknown";

export interface TransferMeter {
  month: string | null;
  resets_on: string | null;
  used_bytes: number;
  mail_out_bytes: number;
  download_bytes: number;
  pool_bytes: number;
  pool_gb: number;
  percent: number | null;
  level: TransferLevel;
  plan: string | null;
  /** K11.6 S5: true at 100 percent, when large downloads (25 MB and more) go slower until the month resets; nothing is refused or billed. */
  slowed: boolean;
  billed: false;
  words: string;
}

/** The text of the billing line: the server's own plain words, or null while the meter is not answering (the old pool line then stays). */
export function transferLineText(m: TransferMeter | null | undefined): string | null {
  if (!m || m.level === "unknown" || typeof m.words !== "string" || m.words.length === 0) return null;
  return m.words;
}

/** True when the company has passed an alert level (the line is shown in the warning colour). */
export function transferWarn(m: TransferMeter | null | undefined): boolean {
  return !!m && (m.level === "70" || m.level === "85" || m.level === "100");
}

export function useTransferMeter(enabled = true) {
  return useQuery<TransferMeter>({
    queryKey: ["dashboard", "transfer"],
    queryFn: () => rpc<TransferMeter>("dashboard.transfer", {}),
    enabled,
    retry: false,
    staleTime: 60_000,
  });
}

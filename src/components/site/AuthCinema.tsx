import { AnimatePresence, motion } from "framer-motion";
import { useEffect, useState } from "react";
import { Link } from "@tanstack/react-router";

import { BrandMark } from "@/components/site/BrandMark";

const taglines = [
  "Mail when it matters.",
  "Chat. Instantly. With ANEXOCHAT.",
  "Real-time conversations. Seamlessly connected.",
  "Work when it's done.",
  "Move in. We carry your mail.",
  "Your domain. Your inbox.",
  "Your data. Export anytime.",
  "Every answer, verified by WASM Kernel.",
];

/* His approved demo (demo/awam-signin-24nov/demo.js); words follow the footer (his 25 Dec 2026 07:37 and 09:10 words). */
const stack: string[] = [
  "A Rust WebAssembly kernel verifies every answer",
  "Rust + Tokio + Axum engine · WebTransport primary, HTTP/3 fallback",
  "WebTransport · QUIC · HTTP/3 · Media over QUIC (IETF MoQ) · Message Signatures with Verified Hashes (RFC 9421) · IETF WIMSE",
  "TLS 1.3 with AES-256-GCM",
  "X25519MLKEM768 post-quantum key exchange",
  "Ed25519 + ML-DSA hybrid signatures",
  "OpenPGP PQC (RFC 9980)",
  "Key transparency log, checked on your own device · both key signatures checked (ML-DSA + EdDSA)",
  "MTA-STS · DMARC (RFC 9989)",
  "Passkeys · DBSC device-bound sessions",
  "PostgreSQL 17 row-level security · Append-only audit tables",
  "SHA-256 + SHA-512 hash chains · Dual-signed responses (Ed25519 + ML-DSA-65) · Merkle logs (RFC 9162)",
];

/**
 * AuthCinema — left-panel cinematic background for the auth surface.
 * Animated gradient breathe (CSS), rotating taglines (Framer Motion).
 * API-free: no external calls. Pure CSS + JS.
 */
export function AuthCinema({ className }: { className?: string }) {
  const [idx, setIdx] = useState(0);

  useEffect(() => {
    const t = setInterval(() => setIdx((i) => (i + 1) % taglines.length), 3000);
    return () => clearInterval(t);
  }, []);

  return (
    <aside
      className={`relative flex w-[440px] shrink-0 flex-col items-center justify-start overflow-hidden ${className ?? ""}`}
    >
      {/* Breathing gradient background */}
      <div className="ax-auth-cinema-bg absolute inset-0" />

      {/* Radial mesh overlay */}
      <div className="ax-auth-cinema-mesh absolute inset-0" />

      {/* Grid + scan line (logo palette) */}
      <div className="ax-auth-grid absolute inset-0" />
      <div className="ax-auth-scan absolute inset-x-0" />

      {/* Subtle grain texture */}
      <div className="absolute inset-0 ax-auth-cinema-grain opacity-[0.03]" />

      <Link
        to="/"
        className="absolute inset-0 z-20"
        aria-label="ANEXOMAIL — go to landing"
      />

      {/* Content. His 28 Dec 2026 09:32 and 10:35 photo: only the technology list moves up to his green mark under the dots; the words above it stay where they were. Held from the top, so a tall form never pushes the list off the window. */}
      <div className="relative z-10 pointer-events-none flex flex-col items-center gap-10 px-14 pt-[35px] text-center">
        <motion.div
          initial={{ opacity: 0, scale: 0.92 }}
          animate={{ opacity: 1, scale: 1 }}
          transition={{ duration: 0.7, ease: "easeOut" }}
        >
          <BrandMark home={false} className="scale-[1.3] origin-center" />
        </motion.div>

        <div className="-mb-3.5 -mr-[.5em] text-[10.5px] uppercase tracking-[0.5em] text-[#C3CCD8]/75">Inside the Global Grid</div>

        {/* Rotating taglines */}
        <div className="relative h-7 w-full overflow-hidden">
          <AnimatePresence mode="wait">
            <motion.p
              key={idx}
              initial={{ opacity: 0, y: 14 }}
              animate={{ opacity: 1, y: 0 }}
              exit={{ opacity: 0, y: -14 }}
              transition={{ duration: 0.45, ease: [0.25, 0.46, 0.45, 0.94] }}
              className={`ax-auth-tag absolute inset-x-0 text-center font-semibold tracking-tight ${taglines[idx].length > 34 ? "text-[14.5px] leading-[28px]" : "text-[17px]"}`}
            >
              {taglines[idx]}
            </motion.p>
          </AnimatePresence>
        </div>

        <div className="flex items-center gap-2">
          {taglines.map((_, i) => (
            <motion.div
              key={i}
              animate={{ opacity: i === idx ? 1 : 0.3, scale: i === idx ? 1 : 0.75 }}
              transition={{ duration: 0.3 }}
              className="h-1.5 w-1.5 rounded-full bg-white"
            />
          ))}
        </div>

        <div className="-mt-[22px] flex flex-col items-center gap-3">
        <div className="h-px w-20 bg-white/15" />

        {/* The whole technology stack */}
        <ul className="flex flex-col gap-[11px] text-left [@media(max-height:720px)]:gap-[6px]" aria-label="Technology">
          {stack.map((text, i) => (
            <motion.li
              key={text}
              initial={{ opacity: 0, x: -10 }}
              animate={{ opacity: 0.9, x: 0 }}
              transition={{ delay: 0.2 + i * 0.1, duration: 0.5, ease: "easeOut" }}
              className={`flex gap-2.5 ${text.length > 48 ? "items-start" : "items-center"}`}
            >
              <span className={`size-[5px] shrink-0 rounded-full bg-[#6FA6F2] shadow-[0_0_8px_#6FA6F2] ${text.length > 48 ? "mt-[7px]" : ""}`} />
              <span className={`text-[12.5px] leading-snug text-[#C3CCD8] [@media(max-height:660px)]:text-[11.5px] ${text.length > 48 ? "" : "whitespace-nowrap"}`}>{text}</span>
            </motion.li>
          ))}
        </ul>
        </div>
      </div>

      {/* Bottom edge fade */}
      <div className="absolute bottom-0 inset-x-0 h-32 bg-gradient-to-t from-black/20 to-transparent" />
    </aside>
  );
}

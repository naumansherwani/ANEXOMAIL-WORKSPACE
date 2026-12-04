# E218 checklist (BL-29CC1-LIVEWIRE, SIDE: FOUNDER, his word 4 Dec 2026 20:17: world-advanced SQL for the 33 oldest unsigned heads, present AND future)
WEB SEARCH 4 Dec 2026: RFC 9162 2.1.4 (a consistency proof shows the older tree is a prefix of the newer, so a signature over the newer root commits to every older row); C2SP tlog-witness (a cosigner never signs a smaller size, so an old head can never be signed late; a signature made now with an old time would be a false claim). Decision: NO backdated signing; an unsigned head is COVERED by the next signed head of its stream, proven in SQL. Covered is its own word, never counted as signed.
RULE 52 HYBRID: the covering head must carry the Ed25519 AND ML-DSA-65 attestation of E210. RULE 52 COMBO: S=yes M=N/A L=yes.
E218-1 Table public.fbridge_head_cover, one row per covered head.
E218-2 Forced row level security.
E218-3 Append-only (row and truncate triggers).
E218-4 SHA-256 hash chain, domain separated and length prefixed (anexo-fbridge-cover-v1).
E218-5 The proof is the RFC 9162 2.1.4.2 consistency verifier of E211 (reused, not rewritten).
E218-6 The covering head must be signed (hybrid attestation exists).
E218-7 The table trigger itself calls the proof: no path can write an unproven cover.
E218-8 The run door works oldest first with its own limit, no newest-50 blind spot.
E218-9 The status door counts signed, covered and waiting as separate words.
E218-10 The audit door recomputes the chain and re-proves every cover.
E218-11 Doors granted to service_role only; PUBLIC, anon, authenticated closed.
E218-12 Rust head_round calls the run door every round (present and future).
E218-13 Selftest rolls back and passes.
E218-14 CHECK_E218 14 lines, all true.
E218-15 A signed head is never covered (no backdated claim).
E218-16 A newest unsigned head waits and is covered after the next signature (future).
FILES: docs/cursor-work/sql/E218_founder_bridge_head_cover.sql, CHECK_E218.sql, server/founder/src/bridge_reader.rs.

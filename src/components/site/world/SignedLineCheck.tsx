import { useEffect, useRef, useState } from "react";

import { changeOne, type SignedLine } from "@/lib/signed-line";

import { WORLD_REFUSE } from "./AlpineWorld";

/** "Do not take our word for it": the visitor's own browser checks a real signed answer of our engine, and refuses it when one letter is changed. */
export function SignedLineCheck() {
  const box = useRef<HTMLDivElement>(null);
  const [line, setLine] = useState<SignedLine | null>(null);
  const [text, setText] = useState("");
  const [verdict, setVerdict] = useState<{ ok: boolean; ms: number } | null>(null);
  const [away, setAway] = useState(false);

  // Asked only when this part of the page comes near.
  useEffect(() => {
    const el = box.current;
    if (!el) return;
    let gone = false;
    const see = new IntersectionObserver(
      ([e]) => {
        if (!e?.isIntersecting) return;
        see.disconnect();
        void import("@/lib/signed-line")
          .then((m) => m.askSignedLine())
          .then((l) => {
            if (gone) return;
            setLine(l);
            setText(l.text);
          })
          .catch(() => {
            if (!gone) setAway(true);
          });
      },
      { rootMargin: "600px" },
    );
    see.observe(el);
    return () => {
      gone = true;
      see.disconnect();
    };
  }, []);

  useEffect(() => {
    if (!line) return;
    const t = performance.now();
    const ok = line.check(text);
    setVerdict({ ok, ms: performance.now() - t });
    window.dispatchEvent(new CustomEvent(WORLD_REFUSE, { detail: !ok }));
  }, [line, text]);

  useEffect(() => () => void window.dispatchEvent(new CustomEvent(WORLD_REFUSE, { detail: false })), []);

  const colour = !verdict ? "#9FB0CE" : verdict.ok ? "#63E2A8" : "#FF6B57";
  return (
    <div ref={box} className="aw-signed" style={{ ["--v" as string]: colour }}>
      <div>
        <h3>Do not take our word for it.</h3>
        <p>Our engine signed this answer a moment ago. Change any letter and your own browser will refuse it.</p>
      </div>
      <div>
        <label htmlFor="aw-signed-text">Signed answer from our engine</label>
        <input id="aw-signed-text" value={line ? text : ""} placeholder={away ? "No answer right now" : "Asking the engine"} disabled={!line} autoComplete="off" spellCheck={false} onChange={(e) => setText(e.target.value)} />
        <div className="aw-verdict">
          <i aria-hidden="true" />
          <span role="status">
            {verdict
              ? verdict.ok
                ? `Genuine. Your browser checked both signatures in ${verdict.ms < 0.1 ? "under 0.1" : verdict.ms.toFixed(1)} ms.`
                : "Refused. One letter is not the one we signed."
              : away
                ? "The engine did not answer just now. Please try again in a moment."
                : "Checking"}
          </span>
        </div>
        <button type="button" disabled={!line} onClick={() => line && setText(text === line.text ? changeOne(line.text) : line.text)}>
          {line && text !== line.text ? "Put it back" : "Change one letter"}
        </button>
      </div>
    </div>
  );
}

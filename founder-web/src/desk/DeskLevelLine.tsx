import { useEffect, useState } from "react";
import { deskCall } from "./desk_kernel";
import { LEVEL_CHECKING, LEVEL_NO, LEVEL_TIP, parseLevel, type LevelState } from "./desk_level_pure";

/** The level line under the sign-in address. It asks the level door when the menu opens and shows a level only after the kernel proved both signatures. */
export function DeskLevelLine() {
  const [s, setS] = useState<LevelState>({ k: "checking" });
  const [n, setN] = useState(0);
  useEffect(() => {
    let on = true; setS({ k: "checking" });
    (async () => {
      try { const r = await deskCall("POST", "/desk/v1/level/me", {}); const v = r.status === 200 ? parseLevel(r.json) : null; if (on) setS(v ? { k: "ok", v } : { k: "no" }); }
      catch { if (on) setS({ k: "no" }); }
    })();
    return () => { on = false; };
  }, [n]);
  if (s.k === "checking") return <div className="dsk-lv" role="status" aria-busy="true"><span className="sk" /><span className="lvs">{LEVEL_CHECKING}</span></div>;
  if (s.k === "no") return <div className="dsk-lv" role="alert"><span className="lvc no"><svg viewBox="0 0 24 24" aria-hidden="true"><circle cx="12" cy="12" r="9" /><path d="M12 8v5M12 16.5v.5" /></svg>{LEVEL_NO.title}</span><span className="lvs">{LEVEL_NO.line}</span><button type="button" role="menuitem" onClick={() => setN((v) => v + 1)}>{LEVEL_NO.retry}</button></div>;
  return <div className="dsk-lv"><span className="lvc" title={LEVEL_TIP}>{s.v.label}<svg viewBox="0 0 24 24" aria-hidden="true"><path d="M5 12.5l4.5 4.5L19 7.5" /></svg><span>Confirmed</span></span><span className="lvs">{s.v.line}</span></div>;
}

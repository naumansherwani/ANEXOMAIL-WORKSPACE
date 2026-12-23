// Business Max compose window (his 23 Dec 2026 01:55 and 01:57 words): "SAME FOUNDER KI TARAH COMPOSE ... MAXIMIZE AUR
// MINIMIZE AUR DRAG AUR DRAG SE SIZE CHOTA BADA". The founder window pattern (normal, large, minimised), written for the
// awam (nothing imported from the founder side): drag by the title bar, resize from the right, left and bottom edges and
// the corners, double-click the title to maximise. The compose itself (every feature) is the same ComposeStudio inside.
import { useCallback, useEffect, useRef, useState, type ReactNode } from "react";
import { Maximize2, Minimize2, Minus, X } from "lucide-react";
import { fitBox, initialBox, moveBox, readSize, resizeBox, SIZE_KEY, type Box, type Edge } from "@/lib/max-compose-window";

type Mode = "normal" | "large" | "min";
const view = () => ({ w: window.innerWidth, h: window.innerHeight });
const phone = () => window.matchMedia?.("(max-width: 639px)").matches ?? false;

export function MaxComposeWindow({ title, onClose, children, sent = false }: { title: string; onClose: () => void; children: ReactNode; sent?: boolean }) {
  const [mode, setMode] = useState<Mode>("normal");
  const [box, setBox] = useState<Box>(() => {
    let saved: { w: number; h: number } | null = null;
    try {
      saved = readSize(window.localStorage.getItem(SIZE_KEY));
    } catch {
      saved = null;
    }
    return initialBox(view(), saved);
  });
  const drag = useRef<{ kind: "move" | Edge; x: number; y: number; start: Box } | null>(null);

  useEffect(() => {
    const onResize = () => setBox((b) => fitBox(b, view()));
    window.addEventListener("resize", onResize);
    return () => window.removeEventListener("resize", onResize);
  }, []);

  const begin = useCallback(
    (kind: "move" | Edge) => (e: React.PointerEvent) => {
      if (mode !== "normal" || phone() || e.button !== 0) return;
      if (kind === "move" && (e.target as HTMLElement).closest("button")) return;
      e.preventDefault();
      (e.currentTarget as HTMLElement).setPointerCapture?.(e.pointerId);
      drag.current = { kind, x: e.clientX, y: e.clientY, start: box };
    },
    [box, mode],
  );
  const moveTo = useCallback((e: React.PointerEvent) => {
    const d = drag.current;
    if (!d) return;
    const dx = e.clientX - d.x;
    const dy = e.clientY - d.y;
    setBox(d.kind === "move" ? moveBox(d.start, dx, dy, view()) : resizeBox(d.start, d.kind, dx, dy, view()));
  }, []);
  const end = useCallback(() => {
    const d = drag.current;
    drag.current = null;
    if (d && d.kind !== "move") {
      setBox((b) => {
        try {
          window.localStorage.setItem(SIZE_KEY, JSON.stringify({ w: b.w, h: b.h }));
        } catch {
          /* the size is a convenience only */
        }
        return b;
      });
    }
  }, []);

  const style = mode === "normal" ? { left: box.x, top: box.y, width: box.w, height: box.h } : undefined;
  const edges: Edge[] = ["e", "w", "s", "se", "sw"];

  return (
    <div data-ax-mcwrap="" data-mode={mode}>
      <aside
        aria-label={title}
        role="dialog"
        data-ax-compose="overlay"
        data-ax-window=""
        data-mode={mode}
        data-ax-sent={sent ? "1" : undefined}
        aria-busy={sent || undefined}
        style={style}
        className="ax-in flex flex-col bg-popover text-foreground"
        onKeyDown={(e) => {
          if (e.key === "Escape" && mode === "large") setMode("normal");
        }}
      >
        <header
          data-ax-titlebar=""
          onPointerDown={begin("move")}
          onPointerMove={moveTo}
          onPointerUp={end}
          onPointerCancel={end}
          onDoubleClick={() => setMode((m) => (m === "large" ? "normal" : "large"))}
          onClick={() => mode === "min" && setMode("normal")}
        >
          <h2>{title}</h2>
          <div data-ax-winbtns="">
            <button type="button" aria-label={mode === "min" ? "Restore" : "Minimise"} onClick={(e) => { e.stopPropagation(); setMode((m) => (m === "min" ? "normal" : "min")); }}>
              <Minus className="size-4" aria-hidden="true" />
            </button>
            <button type="button" aria-label={mode === "large" ? "Make smaller" : "Maximise"} onClick={(e) => { e.stopPropagation(); setMode((m) => (m === "large" ? "normal" : "large")); }}>
              {mode === "large" ? <Minimize2 className="size-4" aria-hidden="true" /> : <Maximize2 className="size-4" aria-hidden="true" />}
            </button>
            <button type="button" aria-label="Close compose" onClick={(e) => { e.stopPropagation(); onClose(); }}>
              <X className="size-4" aria-hidden="true" />
            </button>
          </div>
        </header>
        {sent ? <p role="status" className="sr-only">Sent. You can undo it from the note at the bottom for 30 seconds.</p> : null}
        <div data-ax-winbody="" hidden={mode === "min"}>
          {children}
        </div>
        {mode === "normal"
          ? edges.map((k) => (
              <div key={k} data-ax-rz={k} aria-hidden="true" onPointerDown={begin(k)} onPointerMove={moveTo} onPointerUp={end} onPointerCancel={end} />
            ))
          : null}
      </aside>
    </div>
  );
}

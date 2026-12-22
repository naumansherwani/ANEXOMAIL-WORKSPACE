/**
 * Business Max mailbox, approved demo v3: "Create new label" and "Manage labels" (rename, remove) in the mail rail.
 * Removing a label takes it off the mail; the mail itself is never removed. Shown only on Business Max.
 */
import { Pencil, Plus, Settings2, Trash2 } from "lucide-react";
import { useState } from "react";

import type { MailLabel } from "@/lib/mail";
import { labelNameProblem, useMaxLabelDoor } from "@/lib/max-mailbox";
import { cn } from "@/lib/utils";

export function MaxLabelTools({ labels }: { labels: MailLabel[] }) {
  const door = useMaxLabelDoor();
  const [mode, setMode] = useState<"idle" | "create" | "manage">("idle");
  const [name, setName] = useState("");
  const [editing, setEditing] = useState<string | null>(null);
  const [editName, setEditName] = useState("");
  const [confirm, setConfirm] = useState<string | null>(null);
  const [note, setNote] = useState<string | null>(null);

  const run = (v: { op: "create" | "rename" | "delete"; id?: string; name?: string }, done: string) => {
    setNote(null);
    door.mutate(v, {
      onSuccess: () => {
        setNote(done);
        setName("");
        setEditing(null);
        setConfirm(null);
        if (v.op === "create") setMode("idle");
      },
      onError: (e) => setNote((e as Error).message || "That did not work. Please try again."),
    });
  };

  const btn =
    "ax-press flex min-h-9 items-center gap-2 rounded-lg px-2.5 py-1.5 text-left text-[12px] font-medium text-muted-foreground hover:text-foreground";

  return (
    <div className="flex flex-col gap-1" data-max-labels>
      <div className="flex flex-wrap gap-1">
        <button type="button" className={btn} onClick={() => setMode(mode === "create" ? "idle" : "create")}>
          <Plus className="size-3.5 shrink-0" aria-hidden="true" /> Create new label
        </button>
        <button type="button" className={btn} onClick={() => setMode(mode === "manage" ? "idle" : "manage")}>
          <Settings2 className="size-3.5 shrink-0" aria-hidden="true" /> Manage labels
        </button>
      </div>

      {mode === "create" && (
        <form
          className="flex flex-col gap-1.5 px-1"
          onSubmit={(e) => {
            e.preventDefault();
            const p = labelNameProblem(name);
            if (p) return setNote(p);
            run({ op: "create", name: name.trim() }, "Label created.");
          }}
        >
          <label className="text-[11px] text-muted-foreground" htmlFor="max-new-label">
            Label name
          </label>
          <input
            id="max-new-label"
            value={name}
            maxLength={40}
            onChange={(e) => setName(e.target.value)}
            className="min-h-9 rounded-lg border border-border bg-background px-2 text-[13px] text-foreground"
            placeholder="For example: Contracts"
          />
          <button
            type="submit"
            disabled={door.isPending}
            className="ax-press min-h-9 rounded-lg bg-primary px-3 text-[12px] font-semibold text-primary-foreground disabled:opacity-60"
          >
            Create
          </button>
        </form>
      )}

      {mode === "manage" && (
        <div className="flex flex-col gap-1 px-1">
          {labels.length === 0 ? (
            <p className="ax-caption text-muted-foreground">No labels yet.</p>
          ) : (
            labels.map((l) => (
              <div key={l.id} className="flex flex-col gap-1 rounded-lg border border-border/60 p-1.5">
                {editing === l.id ? (
                  <form
                    className="flex flex-col gap-1"
                    onSubmit={(e) => {
                      e.preventDefault();
                      const p = labelNameProblem(editName);
                      if (p) return setNote(p);
                      run({ op: "rename", id: l.id, name: editName.trim() }, "Label renamed.");
                    }}
                  >
                    <input
                      aria-label={`New name for ${l.name}`}
                      value={editName}
                      maxLength={40}
                      onChange={(e) => setEditName(e.target.value)}
                      className="min-h-9 rounded-lg border border-border bg-background px-2 text-[13px] text-foreground"
                    />
                    <div className="flex gap-1">
                      <button type="submit" className={cn(btn, "text-foreground")}>Save</button>
                      <button type="button" className={btn} onClick={() => setEditing(null)}>Cancel</button>
                    </div>
                  </form>
                ) : (
                  <div className="flex items-center gap-1">
                    <span className="min-w-0 flex-1 truncate text-[13px] text-foreground">{l.name}</span>
                    <button
                      type="button"
                      aria-label={`Rename ${l.name}`}
                      className={btn}
                      onClick={() => {
                        setEditing(l.id);
                        setEditName(l.name);
                      }}
                    >
                      <Pencil className="size-3.5" aria-hidden="true" />
                    </button>
                    <button type="button" aria-label={`Remove ${l.name}`} className={btn} onClick={() => setConfirm(l.id)}>
                      <Trash2 className="size-3.5" aria-hidden="true" />
                    </button>
                  </div>
                )}
                {confirm === l.id && (
                  <div className="flex flex-col gap-1 text-[12px] text-muted-foreground">
                    <span>Remove this label? Your mail stays where it is.</span>
                    <div className="flex gap-1">
                      <button type="button" className={cn(btn, "text-foreground")} onClick={() => run({ op: "delete", id: l.id }, "Label removed.")}>
                        Remove
                      </button>
                      <button type="button" className={btn} onClick={() => setConfirm(null)}>Keep</button>
                    </div>
                  </div>
                )}
              </div>
            ))
          )}
        </div>
      )}

      {note && (
        <p className="ax-caption px-1 text-muted-foreground" role="status">
          {note}
        </p>
      )}
    </div>
  );
}

import type { PolicyDoc } from "@/lib/policy-text";

/** Draws a text a person agrees to, line for line out of the one file whose hash the database keeps. No word is added here. */
export function PolicyText({ doc }: { doc: PolicyDoc }) {
  return (
    <div className="mt-10 max-w-3xl space-y-12">
      <p className="text-base leading-relaxed text-foreground">{doc.intro}</p>
      {doc.sections.map((s) => (
        <section key={s.id} id={s.id} className="scroll-mt-24 space-y-5 border-t border-border pt-8">
          <h2 className="ax-heading text-foreground">{s.h}</h2>
          {s.intro && <p className="text-sm leading-relaxed text-muted-foreground">{s.intro}</p>}
          {s.blocks && (
            <ul className="list-disc space-y-4 pl-5 text-sm leading-relaxed text-muted-foreground marker:text-foreground/50">
              {s.blocks.map((b) => (
                <li key={b.lead}>
                  <strong className="font-semibold text-foreground">{b.lead}</strong> {b.text}
                </li>
              ))}
            </ul>
          )}
          {s.table && (
            <table className="w-full table-fixed border-collapse text-left text-sm">
              <thead>
                <tr>{s.table[0].map((c) => <th key={c} scope="col" className="border-b border-border py-3 pr-4 font-semibold text-foreground">{c}</th>)}</tr>
              </thead>
              <tbody>
                {s.table.slice(1).map((r) => (
                  <tr key={r[0]} className="align-top">
                    <th scope="row" className="border-b border-border py-3 pr-4 font-normal text-muted-foreground">{r[0]}</th>
                    <td className="border-b border-border py-3 font-medium text-foreground">{r[1]}</td>
                  </tr>
                ))}
              </tbody>
            </table>
          )}
        </section>
      ))}
    </div>
  );
}

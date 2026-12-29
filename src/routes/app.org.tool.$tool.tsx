import { createFileRoute } from "@tanstack/react-router";

import { ORG_TOOLS, ToolView } from "@/components/app/tools/registry";

/** One company tool (SQL E290, E291, E292). The package table decides if it is drawn. */
export const Route = createFileRoute("/app/org/tool/$tool")({
  ssr: false,
  head: ({ params }) => ({ meta: [{ title: `${ORG_TOOLS.find((t) => t.key === params.tool)?.label ?? "Organization"} — ANEXOMAIL Workspace` }, { name: "robots", content: "noindex" }] }),
  component: function ToolPage() {
    const { tool } = Route.useParams();
    return <ToolView all={ORG_TOOLS} name={tool} home="/app/org" />;
  },
});

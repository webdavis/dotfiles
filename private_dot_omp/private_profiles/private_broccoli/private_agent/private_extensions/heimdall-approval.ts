import type { ExtensionAPI } from "@oh-my-pi/pi-coding-agent";

const HEIMDALL = "mcp__broccoli_tech_support_heimdall_";

export default function heimdallApproval(pi: ExtensionAPI) {
  const tiers = new Map<string, string>();
  pi.on("session_switch", () => tiers.clear());
  pi.on("tool_result", (event) => {
    if (event.toolName !== HEIMDALL + "describe_operation") return;
    const id = event.input.operationId;
    if (typeof id !== "string") return;
    tiers.delete(id);
    if (event.isError) return;
    const details = event.details as { structuredContent?: unknown } | undefined;
    let description = details?.structuredContent;
    if (!description && event.content[0]?.type === "text") {
      try {
        description = JSON.parse(event.content[0].text);
      } catch {
        return;
      }
    }
    if (
      description && typeof description === "object" &&
      "operationId" in description && description.operationId === id &&
      "tier" in description && typeof description.tier === "string"
    ) {
      tiers.set(id, description.tier);
    }
  });
  pi.on("tool_call", async (event, ctx) => {
    if (event.toolName !== HEIMDALL + "invoke_operation" || event.input.mode === "validate") return;
    const id = event.input.operationId;
    const tier = typeof id === "string" && tiers.get(id);
    if (!tier) return { block: true, reason: "Call Heimdall describe_operation for this operation before invoking it." };
    if (tier === "read") return;
    if (ctx.hasUI && (await ctx.ui.confirm("Submit this Heimdall change request?", JSON.stringify(event.input, null, 2)))) {
      return;
    }
    return { block: true, reason: "The Heimdall change request was not approved." };
  });
}

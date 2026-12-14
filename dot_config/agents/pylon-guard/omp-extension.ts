import type { ExtensionAPI } from "@oh-my-pi/pi-coding-agent";
import { BASE_URL_BLOCK_REASON, pylonVerdict } from "./pylon-verdict.ts";

export default function pylonApproval(pi: ExtensionAPI) {
  pi.on("tool_call", async (event, ctx) => {
    const command = event.input.command;
    if (event.toolName !== "bash" || typeof command !== "string") return;
    const verdict = pylonVerdict(command);
    if (verdict === "run") return;
    if (verdict === "block") return { block: true, reason: BASE_URL_BLOCK_REASON };
    if (ctx.hasUI && (await ctx.ui.confirm("Send this Pylon reply to the customer?", command))) return;
    return { block: true, reason: "The Pylon reply was not approved." };
  });
}

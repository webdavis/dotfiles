import type { ExtensionAPI } from "@oh-my-pi/pi-coding-agent";
import { BASE_URL_BLOCK_REASON, pylonVerdict, writeOperationsFromPylon } from "./pylon-verdict.ts";

export default function pylonApproval(pi: ExtensionAPI, readWriteOperations = writeOperationsFromPylon) {
  let writeOperations: string[][] | null | undefined;
  pi.on("tool_call", async (event, ctx) => {
    const command = event.input.command;
    if (event.toolName !== "bash" || typeof command !== "string") return;
    if (writeOperations === undefined) writeOperations = readWriteOperations();
    const verdict = pylonVerdict(command, writeOperations);
    if (verdict === "run") return;
    if (verdict === "block") return { block: true, reason: BASE_URL_BLOCK_REASON };
    if (ctx.hasUI && (await ctx.ui.confirm("Run this Pylon command?", command))) return;
    return { block: true, reason: "The Pylon command was not approved." };
  });
}

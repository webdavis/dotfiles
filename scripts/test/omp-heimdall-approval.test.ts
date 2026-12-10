import { expect, test } from "bun:test";
import heimdallApproval from "../../private_dot_omp/private_profiles/private_broccoli/private_agent/private_extensions/heimdall-approval.ts";

test("Heimdall previews and verified reads run, but submitting a change needs consent", async () => {
  const handlers = new Map();
  heimdallApproval({ on: (name, fn) => handlers.set(name, fn) });
  const prefix = "mcp__broccoli_tech_support_heimdall_";
  const questions: string[] = [];
  let approve = false;
  const ctx = { hasUI: true, ui: { confirm: async (_title: string, detail: string) => {
    questions.push(detail);
    return approve;
  } } };
  const invoke = (operationId: string, input = {}) =>
    handlers.get("tool_call")({ toolName: prefix + "invoke_operation", input: { operationId, ...input } }, ctx);
  const describe = (operationId: string, tier: string, isError = false) =>
    handlers.get("tool_result")({
      toolName: prefix + "describe_operation",
      input: { operationId },
      isError,
      content: [{ type: "text", text: JSON.stringify({ operationId, tier }) }],
    });

  expect(await invoke("changeConfig", { mode: "validate" })).toBeUndefined();
  expect((await invoke("getConfig")).reason).toContain("describe_operation");
  describe("getConfig", "read");
  expect(await invoke("getConfig")).toBeUndefined();
  expect(questions).toEqual([]);

  describe("getConfig", "read", true);
  expect((await invoke("getConfig")).block).toBe(true);
  describe("changeConfig", "approval_required");
  const target = { targetOrgId: "example-org" };
  expect((await invoke("changeConfig", target)).block).toBe(true);
  expect(questions[0]).toContain("example-org");
  approve = true;
  expect(await invoke("changeConfig", target)).toBeUndefined();
  ctx.hasUI = false;
  expect((await invoke("changeConfig", target)).block).toBe(true);
});

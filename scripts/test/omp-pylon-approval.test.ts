import { beforeEach, describe, expect, test } from "bun:test";
import pylonApproval from "../../dot_config/agents/pylon-guard/omp-extension.ts";

type Verdict = { block: true; reason: string } | undefined;
type Context = { hasUI: boolean; ui: { confirm: (title: string, message: string) => Promise<boolean> } };

let toolIsAboutToRun: (toolName: string, input: object, context: Context) => Promise<Verdict>;
let questions: string[];

const youAnswer = (approves: boolean): Context => ({
  hasUI: true,
  ui: {
    confirm: async (_title, message) => {
      questions.push(message);
      return approves;
    },
  },
});
const NOBODY_TO_ASK: Context = { hasUI: false, ui: { confirm: async () => true } };

const run = (command: string, context = youAnswer(false)) => toolIsAboutToRun("bash", { command }, context);

const guard = () => {
  const handlers: Record<string, (event: object, context: Context) => Promise<Verdict>> = {};
  pylonApproval({
    on: (name: string, handler: (event: object, context: Context) => Promise<Verdict>) => {
      handlers[name] = handler;
    },
  });
  return (toolName: string, input: object, context: Context) => handlers.tool_call({ toolName, input }, context);
};

beforeEach(() => {
  questions = [];
  toolIsAboutToRun = guard();
});

describe("a read-only Pylon command runs without asking", () => {
  test.each([
    "pylon issues get --id 1",
    "pylon issues messages list --id 1",
    "pylon issues threads list --id 1",
    'pylon issues get --id "$n"',
    "/opt/homebrew/bin/pylon issues get --id 1",
    "pylon issues get --id 1 | jq .data",
    "for n in 1 2; do pylon issues get $n; done",
    'pylon issues update --id 1 --state "$state"',
    "x=$(pylon issues get --id 1) && echo \"$x\"",
  ])("%s", async (command) => {
    expect(await run(command)).toBeUndefined();
    expect(questions).toEqual([]);
  });
});

describe("a Pylon change that is not a reply to a customer runs without asking", () => {
  test.each([
    "pylon issues update --id 1 --state closed",
    "pylon issues create-note --issue-id 1 --body-html '<p>x</p>'",
    "pylon issues create-draft-reply --issue-id 1 --body-html '<p>x</p>'",
    "pylon issues link-external-issue --issue-id 1 --source linear --external-issue-id 2",
    "pylon accounts update --id 1 --name x",
    "bash -c 'pylon issues create-draft-reply --issue-id 1'",
  ])("%s", async (command) => {
    expect(await run(command)).toBeUndefined();
    expect(questions).toEqual([]);
  });
});

describe("a request for Pylon's help, schema or version runs without asking", () => {
  test.each([
    "pylon --help",
    "pylon -h",
    "pylon --version",
    "pylon issues --help",
    "pylon issues reply --help",
    "pylon issues help reply",
    "pylon contacts --schema",
    "ls; which pylon psql; pylon --help 2>&1 | head -30",
  ])("%s", async (command) => {
    expect(await run(command)).toBeUndefined();
    expect(questions).toEqual([]);
  });
});

describe("a help flag beside other values still asks, since it could be a reply's text", () => {
  test.each(["pylon issues reply --id 1 --help", "pylon issues reply --id 1 --body --help", 'pylon issues "$verb" --help'])(
    "%s",
    async (command) => {
      await run(command);
      expect(questions).toEqual([command]);
    },
  );
});

describe("a command that only mentions Pylon runs without asking", () => {
  test.each([
    "rg pylon docs",
    "grep -rn 'pylon issues reply' .",
    "cat pylon-notes.md | head -5",
    "fd pylon ~/.config",
    "echo pylon",
    "ls ~/.config/agents/broccoli-tech-support/.agents/skills | rg pylon",
    "cd tickets; mkdir -p 12526/{pylon,investigation,db}",
    "which -a retell psql pylon",
    "cat tickets/11354/reply-sent.md tickets/11354/pylon-note.md | fold -w 200",
    "cd tickets/12526 && sed -i '' 's/a/b/' sent/customer-reply.txt && cat pylon/messages.json | sort",
    "python3 - <<'PY'\nprint('Pylon seconds')\nPY",
    "cat > tickets/1.json <<'EOF'\n{\"note\": \"See Pylon #1 for the customer's reply\"}\nEOF\ncd tickets",
  ])("%s", async (command) => {
    expect(await run(command)).toBeUndefined();
    expect(questions).toEqual([]);
  });
});

describe("a program named at run time runs without asking when its words name no reply", () => {
  test.each([
    'P=/opt/homebrew/opt/libpq/bin/psql; $P -At -c "select 1"',
    'db=mcp__broccoli_tech_support_heimdall_execute_sql; $db "select id from agents"',
    "p=pylon; $p issues get --id 1",
  ])("%s", async (command) => {
    expect(await run(command)).toBeUndefined();
    expect(questions).toEqual([]);
  });
});

describe("a command that can reply to a customer asks first", () => {
  test.each([
    "pylon issues reply --id 1",
    "PYLON issues reply --id 1",
    "/opt/homebrew/bin/pylon issues reply --id 1",
    "'py''lon' issues reply --id 1",
    "py\\lon issues reply --id 1",
    "env X=1 pylon issues reply --id 1",
    "command pylon issues reply --id 1",
    "bash -c 'pylon issues reply --id 1'",
    "echo hi && pylon issues reply --id 1",
    "rg x \"$(pylon issues reply --id 1)\"",
    "echo `pylon issues reply --id 1`",
    "cat <(pylon issues reply --id 1)",
    "cat <<EOF\n$(pylon issues reply --id 1)\nEOF",
    "cat <<'EOF' | sh\npylon issues reply --id 1\nEOF",
    "echo pylon issues reply --id 1 > reply.sh; sh reply.sh",
    "rg --pre 'pylon issues reply' x",
    "fd -x pylon issues reply --id",
    "xargs pylon issues reply < ids",
    "pylon --format json issues reply --id 1",
    'pylon "$noun" reply --id 1',
    "pylon issues \"$verb\" --id 1",
    "pylon issues get --id 1 | sh -c 'pylon issues reply --id 1'",
    "CMD=pylon env sh -c '$CMD issues reply --id 1'",
    "pylon issues create-ai-response --issue-id 1 --ai-agent-id 2",
  ])("%s", async (command) => {
    await run(command);
    expect(questions).toEqual([command]);
  });
});

test("a program named at run time asks first when its words name a reply", async () => {
  await run("p=pyl; ${p}on issues reply --id 1");
  expect(questions).toHaveLength(1);
});

describe("a Pylon call that sets its own environment is blocked without asking, since the environment can redirect it", () => {
  test.each([
    "PYLON_BASE_URL=http://localhost:1 pylon issues get --id 1",
    "HTTPS_PROXY=http://localhost:1 pylon issues get --id 1",
    "export PYLON_BASE_URL=http://localhost:1; pylon issues get --id 1",
  ])("%s", async (command) => {
    expect(await run(command, youAnswer(true))).toEqual({ block: true, reason: expect.stringContaining("environment") });
    expect(questions).toEqual([]);
  });
});

describe("a Pylon call that sends the token elsewhere is blocked without asking", () => {
  test.each([
    "pylon issues get --id 1 --base-url http://localhost:1",
    "/opt/homebrew/bin/pylon issues get --base-url=http://localhost:1 --id 1",
    "PYLON --base-url http://localhost:1 me get",
  ])("%s", async (command) => {
    expect(await run(command, youAnswer(true))).toEqual({ block: true, reason: expect.stringContaining("--base-url") });
    expect(questions).toEqual([]);
  });
});

test("an approved command runs", async () => {
  expect(await run("pylon issues reply --id 1", youAnswer(true))).toBeUndefined();
});

test("a declined command is blocked", async () => {
  expect(await run("pylon issues reply --id 1", youAnswer(false))).toEqual({
    block: true,
    reason: expect.stringContaining("not approved"),
  });
});

test("a command that needs approval is blocked when nobody can answer", async () => {
  expect(await run("pylon issues reply --id 1", NOBODY_TO_ASK)).toEqual({
    block: true,
    reason: expect.stringContaining("not approved"),
  });
});

test("tools other than bash are left alone", async () => {
  expect(await toolIsAboutToRun("eval", { code: "pylon issues reply" }, youAnswer(false))).toBeUndefined();
  expect(questions).toEqual([]);
});

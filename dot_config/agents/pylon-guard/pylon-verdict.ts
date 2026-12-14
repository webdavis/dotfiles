import { spawnSync } from "node:child_process";
import { simpleCommandsIn } from "./shell-commands.ts";

export type PylonVerdict = "run" | "ask" | "block";

export const BASE_URL_BLOCK_REASON =
  "A pylon call with --base-url or its own environment could send the Pylon token to another server.";

const TEXT_TOOL_RUNS_A_PROGRAM_WHEN: Record<string, (args: string[]) => boolean> = {
  cat: () => false,
  echo: () => false,
  fd: (args) => args.some((arg) => /^--exec(-batch)?(=|$)/.test(arg) || /^-[^-]*[xX]/.test(arg)),
  grep: () => false,
  head: () => false,
  jq: () => false,
  ls: () => false,
  printf: () => false,
  rg: (args) => args.some((arg) => /^--(pre|hostname-bin)(=|$)/.test(arg)),
  tail: () => false,
  wc: () => false,
  which: () => false,
};

export function writeOperationsFromPylon(): string[][] | null {
  const { status, stdout } = spawnSync("pylon", ["--schema"], { encoding: "utf8" });
  return status === 0 ? writeOperationsIn(stdout) : null;
}

type Operation = { httpMethod: string; operation: string };

export function writeOperationsIn(schema: string): string[][] | null {
  let operations: unknown;
  try {
    ({ operations } = JSON.parse(schema));
  } catch {
    return null;
  }
  if (!Array.isArray(operations)) return null;
  return (operations as Operation[])
    .filter(({ httpMethod, operation }) => httpMethod !== "GET" && !operation.endsWith(".search"))
    .map(({ operation }) => operation.split("."));
}

export function pylonVerdict(script: string, writeOperations: string[][] | null): PylonVerdict {
  let verdict: "run" | "ask" = "run";
  let mentionsPylon = false;
  let runsAnotherProgram = false;
  for (const { assignments, program, args, hereDocuments } of simpleCommandsIn(script)) {
    const programIsNamedAtRunTime = program !== undefined && !program.isLiteral;
    if (programIsNamedAtRunTime) {
      verdict = "ask";
      continue;
    }
    const name = program?.text.slice(program.text.lastIndexOf("/") + 1).toLowerCase();
    if (name === "pylon") {
      const sendsTheTokenElsewhere = assignments.length > 0 || args.some((arg) => arg.text.startsWith("--base-url"));
      if (sendsTheTokenElsewhere) return "block";
      if (writeOperations === null) {
        verdict = "ask";
        continue;
      }
      const literals = args.filter((arg) => arg.isLiteral).map((arg) => arg.text);
      const couldBeACommandWord = args.some(
        (arg, index) => !arg.isLiteral && !args[index - 1]?.text.startsWith("-"),
      );
      const changesPylon =
        couldBeACommandWord || writeOperations.some((words) => containsInOrder(literals, words));
      if (changesPylon && !asksOnlyForHelp(args)) verdict = "ask";
      continue;
    }
    const words = [...assignments, ...(program ? [program] : []), ...args].map((word) => word.text);
    if (words.some((text) => text.startsWith("PYLON_BASE_URL="))) return "block";
    mentionsPylon ||= [...words, ...hereDocuments].some((text) => /pylon/i.test(text));
    const textToolRunsAProgram = name === undefined ? () => false : TEXT_TOOL_RUNS_A_PROGRAM_WHEN[name];
    runsAnotherProgram ||= textToolRunsAProgram === undefined || textToolRunsAProgram(args.map((arg) => arg.text));
  }
  const anotherProgramCouldRunPylon = mentionsPylon && runsAnotherProgram;
  return anotherProgramCouldRunPylon ? "ask" : verdict;
}

function containsInOrder(texts: string[], words: string[]): boolean {
  let matched = 0;
  for (const text of texts) if (text === words[matched]) matched++;
  return matched === words.length;
}

const HELP_REQUESTS = new Set(["--help", "-h", "help", "--schema", "--version", "-V"]);

function asksOnlyForHelp(args: { text: string; isLiteral: boolean }[]): boolean {
  const onlyCommandWordsAndHelp = args.every(
    (arg) => arg.isLiteral && (HELP_REQUESTS.has(arg.text) || /^[a-z][a-z-]*$/.test(arg.text)),
  );
  return onlyCommandWordsAndHelp && args.some((arg) => HELP_REQUESTS.has(arg.text));
}

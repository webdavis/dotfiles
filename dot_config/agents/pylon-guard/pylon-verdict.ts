import { simpleCommandsIn, type Word } from "./shell-commands.ts";

export type PylonVerdict = "run" | "ask" | "block";

export const BASE_URL_BLOCK_REASON =
  "A pylon call with --base-url or its own environment could send the Pylon token to another server.";

// shortcut: names the two operations that reach a customer today, add any that Pylon's CLI gains.
const REPLIES_TO_A_CUSTOMER = [
  ["issues", "reply"],
  ["issues", "create-ai-response"],
];

const NAMES_A_REPLY = /(?<![\w-])issues(?![\w-]).{0,60}?(?<![\w-])(reply|create-ai-response)(?![\w-])/is;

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

// shortcut: a reply sent by a script file, or with its words built at run time, is not seen.
export function pylonVerdict(script: string): PylonVerdict {
  let verdict: "run" | "ask" = "run";
  let mentionsPylon = false;
  let namesAReply = false;
  let runsAnotherProgram = false;
  for (const { assignments, program, args, hereDocuments } of simpleCommandsIn(script)) {
    const literals = args.filter((arg) => arg.isLiteral).map((arg) => arg.text);
    const wordsNameAReply = REPLIES_TO_A_CUSTOMER.some((words) => containsInOrder(literals, words));
    const programIsNamedAtRunTime = program !== undefined && !program.isLiteral;
    if (programIsNamedAtRunTime) {
      if (wordsNameAReply) verdict = "ask";
      continue;
    }
    const name = program?.text.slice(program.text.lastIndexOf("/") + 1).toLowerCase();
    if (name === "pylon") {
      const sendsTheTokenElsewhere = assignments.length > 0 || args.some((arg) => arg.text.startsWith("--base-url"));
      if (sendsTheTokenElsewhere) return "block";
      const runTimeWordsCouldNameAReply = REPLIES_TO_A_CUSTOMER.some((words) => couldBeNamedBy(args, words));
      if ((runTimeWordsCouldNameAReply || wordsNameAReply) && !asksOnlyForHelp(args)) verdict = "ask";
      continue;
    }
    const words = [...assignments, ...(program ? [program] : []), ...args].map((word) => word.text);
    if (words.some((text) => text.startsWith("PYLON_BASE_URL="))) return "block";
    const texts = [...words, words.join(" "), ...hereDocuments];
    mentionsPylon ||= texts.some((text) => /pylon/i.test(text));
    namesAReply ||= texts.some((text) => NAMES_A_REPLY.test(text));
    const textToolRunsAProgram = name === undefined ? () => false : TEXT_TOOL_RUNS_A_PROGRAM_WHEN[name];
    runsAnotherProgram ||= textToolRunsAProgram === undefined || textToolRunsAProgram(args.map((arg) => arg.text));
  }
  const anotherProgramCouldReply = mentionsPylon && namesAReply && runsAnotherProgram;
  return anotherProgramCouldReply ? "ask" : verdict;
}

function containsInOrder(texts: string[], words: string[]): boolean {
  let matched = 0;
  for (const text of texts) if (text === words[matched]) matched++;
  return matched === words.length;
}

function couldBeNamedBy(args: Word[], words: string[]): boolean {
  const commandWords = args.filter((arg) => !arg.text.startsWith("-"));
  return commandWords.some((_, start) =>
    words.every((word, offset) => {
      const candidate = commandWords[start + offset];
      return candidate !== undefined && (!candidate.isLiteral || candidate.text === word);
    }),
  );
}

const HELP_REQUESTS = new Set(["--help", "-h", "help", "--schema", "--version", "-V"]);

function asksOnlyForHelp(args: { text: string; isLiteral: boolean }[]): boolean {
  const onlyCommandWordsAndHelp = args.every(
    (arg) => arg.isLiteral && (HELP_REQUESTS.has(arg.text) || /^[a-z][a-z-]*$/.test(arg.text)),
  );
  return onlyCommandWordsAndHelp && args.some((arg) => HELP_REQUESTS.has(arg.text));
}

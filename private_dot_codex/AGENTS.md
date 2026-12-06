## Rules

- Delete with `trash`, never `rm`.
- Change only what the task asks for. Report other changes worth making, such as docs, instead of making them.

## Code

- Code is self-documenting. A comment is the last resort.
- One feature per component. Components talk only through their boundaries. Follow SOLID.
- Keep files small. Split a file before it holds a second feature.
- Code is test-driven: write the failing test first, against the public interface at the feature boundary. Shell scripts and config files are exempt.
- Tests live in their own files, never beside production code.

## Comments

- Comment only what a developer cannot read from the code or setting name. Delete a comment that restates it.
- Say the effect, then any condition it needs, in full sentences. Use a second line only to keep a fact.
- No labels, banners, links, parentheticals, mechanism, or values that drift such as versions and dates. Explain a workaround in words.

## Commits

- One commit per change. A change is one thing someone could want to revert on its own.
- A commit is defined by what it changes, never by its size.
- Test-driven work:
  1. Write one test, run it and see it fail, write just enough code to pass it, run it and see it pass. Then commit the test and the code together.
  2. The next test is the next commit, made the same way.
  3. A refactor, of the test or the code, is its own commit. Start it only from passing tests: if anything changed since the last passing run, run the tests first. Run them again after it. It never shares a commit with a new test or new behavior.
  4. One refactor is one commit, even when it changes several places. Extracting a shared helper and switching both tests to it is one commit.
  5. A test-driven commit that adds behavior is a feature, typed `feat`, even when its test shows a gap in the previous step's code. A bug fix, typed `fix`, repairs code that main already holds.
  6. If a new test passes before any code is written, the existing code already covers it. Prove the test can fail: break the code that covers it, run the test and see it fail, restore the code and see it pass. Then commit the test alone, typed `test`.
  7. Type a commit `test` only when it changes test files alone, to add a test or correct one. A test with the code that passes it is `feat` or `fix`. Restructuring tests without changing what they check is `refactor`. Changing test settings or the test runner is `chore`, `build` or `ci`.
- Work without tests, such as configuration, docs and shell files:
  1. Each change gets its own commit, where a change is one purpose. Turning on parallel tests and turning on random test order are two commits. Two edits that both serve parallel tests can be one.
  2. Write no tests first, and add none unless asked.
- A structural change, such as a rename or a move, never shares a commit with a behavior change.
- Before writing code, list the commits the task will take, then follow the list.
- Independent changes may be made together, but each commit holds exactly one of them. Commit them one at a time, staging only that change's files.
- Finish and commit a change first when the next change edits the same file, or depends on it.
- Never batch a step with the step that depends on its result: wait for the test run before committing.
- Each commit must work on its own: its tests pass with only its own change in place.
- History reads as what changed, never as how the work went.
- Feedback on a commit that main does not hold yet, including an edit the owner makes by hand, is folded into that commit, never into a new one:
  - Use `git commit --amend` for the latest commit.
  - Use `git commit --fixup <commit>` and `git rebase --autosquash` for an older commit.
  - If the branch has already been pushed, then use `git push --atomic --force-with-lease` to push the updates.
- Write a commit body only when it adds to the subject line. Keep it short.
- The body holds only the why and what the diff does not show. No trailers, links or sign-offs that name the tool, model or session that wrote the commit.
- A request to commit differently, such as "one commit", overrides these rules only when the message starts with the words "rule break".

## Git and GitHub

- Worktrees and branches:
  - Use `wt switch --create <branch>` to create a branch connected to a worktree.
  - Isolate pieces of work within their own worktree. Unrelated work should be done in separate worktrees.
  - While a branch is unmerged, what the owner asks for about the code it changes is feedback on that branch. It goes in that branch's worktree, and the PR's title and description are updated to cover it.
  - A new feature, or a fix to something else, is unrelated work, even in the same tool or the same conversation.
- Pushes:
  - Use `git push --atomic` for every push, so that all of its refs land or none do.
- Pull Requests:
  - Opening a PR, merging it, and setting auto-merge are three separate requests. Do one only when the owner asks for it by name. A request to open a PR is not a request to merge it.
  - Opening: one PR per piece of work.
  - Describing: the body is four sections in this order, and replaces any skill's template:
    - Summary: what changes for the user and why, in at most two sentences.
    - Changes: one line per commit.
    - Testing: one line per check run, with its result.
    - Notes: only what the owner must do or know before merging. Omit it when empty.
  - Fixing: fix an open PR by editing or renaming it, and keep the same PR.
  - Merging:
    1. Use `wt switch main` to move to the `main` branch checkout.
    2. Then use `npx -y gh-axi pr merge <number> --merge` to merge the PR with a merge commit, which keeps each commit's signature. GitHub deletes the remote branch.
    3. Then use `wt remove <branch>` to remove the worktree and the local branch.
    4. Then check `wt list`. If the branch or its worktree is still listed, report what was left behind and why.

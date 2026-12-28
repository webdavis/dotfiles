## Rules

- Delete with `trash`, never `rm`.
- Change only what the task asks for. Report other changes worth making, such as docs, instead of making them.

## Code

- Code is self-documenting. A comment is the last resort.
- Keep files small. Split a file before it holds a second feature.
- Tests live in their own files, never beside production code.

## Comments

- Comment only what a developer cannot read from the code or setting name. Delete a comment that restates it.
- Say the effect, then any condition it needs, in full sentences. Use a second line only to keep a fact.
- No labels, banners, links, parentheticals, mechanism, or values that drift such as versions and dates. Explain a workaround in words.

## Architecture

Classify the change by what it delivers. Product behavior includes application and plugin features, even when a script implements them. Personal configuration, one-off scripts and tools used only to develop the product are not product features. Follow existing conventions for those tasks without introducing application layers. Judge mixed changes separately, regardless of language or repository.

### Work from the feature outward

- Start with the behavior the user needs. Name the domain operation, its inputs, outcomes and failures before choosing storage, transport or presentation. When extending a feature, trace the existing path from caller to decision first.
- Identify the product’s primary operation. For a new application, plugin or feature library centered on that operation, its own named contract is mandatory. This requirement comes before the test for additional abstractions. The feature owns its model and a small named interface, protocol or trait, even with one implementation. In languages without those constructs, use a named, substitutable callable contract. Keep the feature vocabulary in the contract, not the provider's types or the screen's layout. Test implementations through the contract.
- A new product feature requires TDD, not necessarily a new core. Reuse existing boundaries. Keep a simple transformation in one function or file until responsibilities genuinely change independently. Do not create a package, framework or layer just to satisfy a naming convention.
- A feature may need several components. Give each one responsibility. Keep reusable rules in deterministic domain values or functions. A use case coordinates work. Every entry point uses the same decision path. No caller may bypass policy by going directly to a client or store.
- Add another boundary only for a current need: protecting a rule, isolating an outside dependency, allowing independent replacement, enabling fast deterministic tests or separating unrelated responsibilities. Keep simple values and pure policies simple. Do not wrap an existing decision merely to give it an interface.

### Make dependencies replaceable

- Group related source and tests by feature in separate, corresponding folders. Hide internals. Prefer one package unless isolation, reuse or independent delivery requires another. Enforce allowed dependencies with visibility rules or an automated dependency check where the language cannot.
- The consumer defines the smallest contract it needs. Separate optional capabilities so no implementation needs a dummy method. Different implementations must honor the same behavior, including failures. Keep distinct outcomes distinct when callers must respond differently.
- Inject stable collaborators through constructors or factories. Pass changing inputs such as a ticket ID or time range to operations. Hide external tools, host frameworks, storage and clocks behind feature-facing contracts. Never introduce a singleton without explicit approval. If approved, inject it from the composition root.
- Keep I/O in adapters. Map raw responses and external errors at the edge. Presenters own display wording, formatting and layout. The composition root constructs, connects and starts components. Keep parsing, business decisions and runtime policies out of both the root and its inline callbacks.
- Prefer adding a conforming implementation over branching on a provider in existing code. Adapt incompatible contracts, decorate an operation to add behavior, or compose alternatives behind the same interface when needed. Keep each policy independently testable.
- Name ordinary implementations with a qualifier followed by the contract name. For example, `RemoteTicketLoader` implements `TicketLoader`, returns `Ticket` values and accepts an `HTTPClient`. Assembly supplies `URLSessionHTTPClient`. Name wrappers for the contract, job and pattern, as in `TicketLoaderCacheDecorator`.

### Check the design

When adding or changing a business rule, make the first behavioral test exercise it without its host. For a new core capability, name the contract the caller will use and the concrete implementation under test. Trace from the caller inward: the caller must be able to substitute the whole feature, not only its clients. Verify this by giving the same caller two implementations without changing its code. A provider interface alone fails this check.

- Run the policy test in the language runtime without starting the host, UI, database or network. Keep the policy importable separately from host registration. It must work without host globals, even for convenience helpers. Use plain inputs rather than a fake copy of the whole host.
- Supply a second implementation through the same contract in a test. The caller and policy must not change. Honor the alternative’s result even at thresholds and early returns. Never ship an extra implementation just for this check. Where a client is replaceable, substitute it independently of the feature implementation.
- Trace each changed entry point to the same rule. Check a new module boundary rejects a forbidden dependency, not just that today's imports look right. Use the project's existing checks when possible.

For changed boundaries, report the contract and implementation, the host-free check and the substitution or dependency check that proved isolation. State any missing evidence. A working UI, folder layout or diagram alone is not a pass. For a requested design review, show the relevant modules, `<Contracts>`, implementations and composition root. Distinguish source dependencies from runtime calls.

## Tests

Use TDD for new or changed product behavior. Write one behavioral test at the public boundary. Run it separately and observe the intended failure before editing production code. If the API does not exist yet, confirm the failure names that missing API. An unrelated build or tooling error does not count. Make the smallest change, rerun the test and see it pass before continuing. Do not combine the failing run, implementation and passing run into one command.

For non-product work, inspect or exercise the result directly. Do not add a test suite or write assertions to pin configuration choices. Repeated use alone does not make a development tool a product.

For product tests:

- Use classicist Arrange–Act–Assert. A `makeSUT` helper, named idiomatically, constructs the implementation and returns it with the collaborators the test needs. Keep scenario inputs and expected results visible. No artificial object for a pure function.
- Use real domain collaborators. Substitute external dependencies at their contracts. Prefer small spies over mocks with scripted expectations. Act once and assert the outcome, state change or significant effect, including a forbidden action that must not occur. Keep production rules DRY and tests DAMP.
- Keep the development loop to deterministic unit tests that run in milliseconds. Use controlled time and small inputs, no waiting or live services. Run focused tests and affected callers' fast tests. Use narrow integration checks for risks units cannot cover. Reserve rare, necessary end-to-end tests for pre-PR checks and CI.
- Check owned resources on success, failure and cancellation where applicable. For reference counting, register weak references in `makeSUT` and verify release after test-owned references are gone. For scoped ownership, verify cleanup on drop. For garbage collection, test explicit cleanup and use retention tools rather than collection timing. For manual allocation, use a leak detector or tracking allocator.
- If proving a test catches a defect, introduce the fault only in a disposable copy. Interruption must leave the deliverable intact. Verify the final, unmodified solution and its affected callers after the last edit.

## Development pace and review

- Before editing, name the outcome and affected callers. For product behavior, work from the smallest failing example. Batch independent reads, not the test, edit and rerun that depend on one another.
- During development run the focused test. After a correction run the failed check and affected callers. Reuse green evidence for unchanged inputs. Save broader checks for the completed change, CI or a concrete risk they alone cover. Never trade a required check for speed.
- Review the completed change once, after the checks pass. If an independent reviewer owns that pass, the implementer does not also review. Collect all blockers together. Each needs a violated requirement, concrete impact and a way to verify the fix. Preferences and unrelated improvements do not block.
- Fix confirmed blockers within scope, using a failing regression test for each product defect. Verify the fixes and affected callers without reopening the review. If a blocker remains, evidence is missing or a required approval is outstanding, stop and report exactly what is unresolved. Do not ask another reviewer for a more favorable verdict.
- Stop when the criteria pass and blockers are resolved. Only new scope, a newly demonstrated material risk or a mandatory approval warrants another review. Limit it to that change.

## Commits

- One commit per change. A change is one thing someone could want to revert on its own.
- A commit is defined by what it changes, never by its size.
- Test-driven work:
  1. Write one test, run it and see it fail, write just enough code to pass it, run it and see it pass. Then commit the test and the code together.
  2. The next test is the next commit, made the same way.
  3. A refactor, of the test or the code, is its own commit. Start it only from passing tests: if anything changed since the last passing run, run the tests first. Run them again after it. It never shares a commit with a new test or new behavior.
  4. One refactor is one commit, even when it changes several places. Extracting a shared helper and switching both tests to it is one commit.
  5. A test-driven commit that adds behavior is a feature, typed `feat`, even when its test shows a gap in the previous step's code. A bug fix, typed `fix`, repairs code that main already holds.
  6. If a new test passes before any code is written, prove it catches the intended defect in a disposable copy. Verify the unchanged implementation passes. Then commit the test alone, typed `test`.
  7. Type a commit `test` only when it changes test files alone, to add a test or correct one. A test with the code that passes it is `feat` or `fix`. Restructuring tests without changing what they check is `refactor`. Changing test settings or the test runner is `chore`, `build` or `ci`.
- Work outside TDD as classified under Tests:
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
  - Fixing: fix an open PR by editing or renaming it, and keep the same PR.
  - Merging:
    1. Use `wt switch main` to move to the `main` branch checkout.
    2. Then use `npx -y gh-axi pr merge <number> --merge` to merge the PR with a merge commit, which keeps each commit's signature. GitHub deletes the remote branch.
    3. Then use `wt remove <branch>` to remove the worktree and the local branch.
    4. Then check `wt list`. If the branch or its worktree is still listed, report what was left behind and why.

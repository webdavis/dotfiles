#!/usr/bin/env bash
# Succeeds when vim.pack's lock file holds a full commit for every plugin packtools installs from a remote.
# Otherwise it says what is wrong on stderr and fails.

set -euo pipefail

lock_parses_with_full_commits() {
  local lock=$1
  jq -e '(.plugins | type) == "object" and (.plugins | length) > 0
    and all(.plugins[]; ((.rev // "") | test("^[0-9a-f]{40}$")) and ((.src // "") | length > 0))' "$lock" >/dev/null 2>&1
}

# packtools prints its list as one JSON line on stdout, while vim.pack prints its progress on stderr.
# A local folder never reaches vim.pack, so it has no lock line.
remote_plugin_names() {
  nvim --headless -c "lua require('pantry.packtools').json('list')" +qa 2>/dev/null | grep '^\[' | tail -n 1 |
    jq -r '.[] | select(.state != "local") | .name' | sort -u
}

locked_plugin_names() {
  local lock=$1
  jq -r '.plugins | keys[]' "$lock" | sort -u
}

main() {
  local lock=$1 wanted unlocked
  if ! lock_parses_with_full_commits "$lock"; then
    printf 'the lock file is empty, unreadable, or holds something other than a full commit\n' >&2
    return 1
  fi
  wanted="$(remote_plugin_names || true)"
  if [[ -z $wanted ]]; then
    printf 'Neovim did not say which plugins it installs, so the lock file could not be checked\n' >&2
    return 1
  fi
  unlocked="$(comm -23 <(printf '%s\n' "$wanted") <(locked_plugin_names "$lock") | tr '\n' ' ')"
  if [[ -n $unlocked ]]; then
    printf 'the lock file has no line for: %s\n' "$unlocked" >&2
    return 1
  fi
}

main "$@"

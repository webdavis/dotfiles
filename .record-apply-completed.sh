#!/usr/bin/env bash

set -euo pipefail

# chezmoi runs this after an apply that completes, and skips it when a prompt is cancelled.
# The apply wrapper fails an apply that never created this file.

check_apply_runs_under_the_wrapper() {
  [[ -n ${CHEZMOI_APPLY_COMPLETED_FILE:-} ]]
}

record_that_the_apply_completed() {
  touch "$CHEZMOI_APPLY_COMPLETED_FILE"
}

if check_apply_runs_under_the_wrapper; then
  record_that_the_apply_completed
fi

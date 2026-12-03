#!/usr/bin/env bash

set -uo pipefail

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
readonly REPO_ROOT
readonly apply_logged="$REPO_ROOT/scripts/chezmoi-apply-logged.sh"
readonly apply_hook="$REPO_ROOT/.record-apply-completed.sh"
readonly print_lib="$REPO_ROOT/.chezmoitemplates/cli-print-style-lib.sh.tmpl"

scratch_folder="$(mktemp -d)"
readonly scratch_folder
failures=0

expect() {
  local label=$1 got=$2 wanted=$3
  if [[ $got == "$wanted" ]]; then
    printf 'ok    %s\n' "$label"
    return
  fi
  printf 'FAIL  %s\n      got:    %s\n      wanted: %s\n' "$label" "$got" "$wanted"
  failures=$((failures + 1))
}

install_chezmoi_stand_in_that_prints() {
  local case_folder=$1 apply_output=$2
  mkdir "$case_folder/bin"
  printf '%s\n' "$apply_output" >"$case_folder/output"
  printf '#!/bin/sh\ncat "%s"\n' "$case_folder/output" >"$case_folder/bin/chezmoi"
  chmod +x "$case_folder/bin/chezmoi"
}

run_logged_apply_with_stand_in() {
  local case_folder=$1
  CHEZMOI_APPLY_LOG_DIR="$case_folder/logs" PATH="$case_folder/bin:$PATH" "$apply_logged" >/dev/null 2>&1 </dev/null
}

lines_between_header_and_footer() {
  local log=$1
  sed -n '/^apply output:$/,/^finished: /p' "$log" | sed '1d;$d' | sed '$d'
}

log_of_an_apply_that_prints() {
  local apply_output=$1 case_folder
  case_folder="$(mktemp -d "$scratch_folder/case.XXXXXX")"
  install_chezmoi_stand_in_that_prints "$case_folder" "$apply_output"
  run_logged_apply_with_stand_in "$case_folder"
  lines_between_header_and_footer "$case_folder/logs/latest.apply.log"
}

last_log_lines_of_an_apply_that_exits_0_without_running_its_hook() {
  local case_folder
  case_folder="$(mktemp -d "$scratch_folder/case.XXXXXX")"
  install_chezmoi_stand_in_that_prints "$case_folder" 'Unlock vault: '
  run_logged_apply_with_stand_in "$case_folder"
  tail -3 "$case_folder/logs/latest.apply.log"
}

result_of_an_apply_that_runs_its_hook() {
  local case_folder
  case_folder="$(mktemp -d "$scratch_folder/case.XXXXXX")"
  install_chezmoi_stand_in_that_prints "$case_folder" 'done'
  printf '"%s"\n' "$apply_hook" >>"$case_folder/bin/chezmoi"
  run_logged_apply_with_stand_in "$case_folder"
  tail -1 "$case_folder/logs/latest.apply.log"
}

install_chezmoi_stand_in_that_reports_a_section() {
  local case_folder=$1
  mkdir "$case_folder/bin"
  printf '#!/bin/sh\nREPORT_LIB_PLAIN=1 bash -c '\''source "%s"; report_section age "encryption key"'\''\n' "$print_lib" >"$case_folder/bin/chezmoi"
  chmod +x "$case_folder/bin/chezmoi"
}

header_the_log_holds_for_a_step() {
  local case_folder
  case_folder="$(mktemp -d "$scratch_folder/case.XXXXXX")"
  install_chezmoi_stand_in_that_reports_a_section "$case_folder"
  run_logged_apply_with_stand_in "$case_folder"
  lines_between_header_and_footer "$case_folder/logs/latest.apply.log" | grep '^age' | sed -E 's/[0-9]+s\]/Ns]/'
}

header_printed_with_the_start_time() {
  local started_at=$1
  # shellcheck disable=SC2016
  CHEZMOI_APPLY_STARTED_AT="$started_at" REPORT_LIB_PLAIN=1 bash -c 'source "$1"; report_section age "encryption key"' _ "$print_lib" | grep '^age' | sed -E 's/[0-9]+s\]/Ns]/'
}

header_printed_without_a_start_time() {
  # shellcheck disable=SC2016
  env -u CHEZMOI_APPLY_STARTED_AT REPORT_LIB_PLAIN=1 bash -c 'source "$1"; report_section age "encryption key"' _ "$print_lib" | grep '^age'
}

readonly steps_with_times=$'age ── key [at 0s]\nnvim ── plugins [at 2s]\ngpg ── sign [at 12s]'

step_names_in_the_slowest_steps_table_of_the_log() {
  local case_folder
  case_folder="$(mktemp -d "$scratch_folder/case.XXXXXX")"
  install_chezmoi_stand_in_that_prints "$case_folder" "$steps_with_times"
  run_logged_apply_with_stand_in "$case_folder"
  sed -n '/^Slowest steps$/,/^finished: /p' "$case_folder/logs/latest.apply.log" | grep '▬' | sed -E 's/^ *[0-9]+s[ ▬]*[0-9]+% +//' | tr -s ' '
}

terminal_text_after_an_apply_with_timed_steps() {
  local case_folder
  case_folder="$(mktemp -d "$scratch_folder/case.XXXXXX")"
  install_chezmoi_stand_in_that_prints "$case_folder" "$steps_with_times"
  CHEZMOI_APPLY_LOG_DIR="$case_folder/logs" PATH="$case_folder/bin:$PATH" "$apply_logged" 2>&1 >/dev/null </dev/null
}

readonly steps_that_run_past_999_seconds=$'age ── a [at 0s]\nnvim ── b [at 5s]\ngpg ── c [at 1005s]'

widths_of_the_time_column_in_the_slowest_steps_table() {
  local case_folder
  case_folder="$(mktemp -d "$scratch_folder/case.XXXXXX")"
  install_chezmoi_stand_in_that_prints "$case_folder" "$steps_that_run_past_999_seconds"
  run_logged_apply_with_stand_in "$case_folder"
  sed -n '/^Slowest steps$/,/^finished: /p' "$case_folder/logs/latest.apply.log" | grep '^ ' | sed -E 's/^( *[0-9]+s  ).*/\1/' | awk '{ print length($0) }' | sort -u | wc -l | tr -d ' '
}

colored_terminal_text_after_an_apply_with_timed_steps() {
  local case_folder
  case_folder="$(mktemp -d "$scratch_folder/case.XXXXXX")"
  install_chezmoi_stand_in_that_prints "$case_folder" "$steps_with_times"
  script -q /dev/null env -u NO_COLOR CHEZMOI_APPLY_LOG_DIR="$case_folder/logs" PATH="$case_folder/bin:$PATH" "$apply_logged" </dev/null
}

readonly steps_with_a_password_wait=$'age ── key [at 0s]\nwaited 8s for the password\nnvim ── plugins [at 10s]\ngpg ── sign [at 15s]'
readonly sudo_session_lib="$REPO_ROOT/.chezmoitemplates/sudo-session.sh.tmpl"

slowest_steps_table_of_the_log_for_an_apply_that_prints() {
  local case_folder
  case_folder="$(mktemp -d "$scratch_folder/case.XXXXXX")"
  install_chezmoi_stand_in_that_prints "$case_folder" "$1"
  run_logged_apply_with_stand_in "$case_folder"
  sed -n '/^Slowest steps$/,/^finished: /p' "$case_folder/logs/latest.apply.log"
}

step_names_in_the_table_after_a_password_wait() {
  slowest_steps_table_of_the_log_for_an_apply_that_prints "$steps_with_a_password_wait" | grep '▬' | sed -E 's/^ *[0-9]+s[ ▬]*[0-9]+% +//' | tr -s ' '
}

password_wait_line_of_the_table() {
  slowest_steps_table_of_the_log_for_an_apply_that_prints "$1" | grep 'password prompt' | sed -E 's/^ +//'
}

what_authenticating_sudo_prints_when_sudo_takes() {
  bash -c 'source "$1"; delay=$2; sudo() { sleep "$delay"; }; keep_sudo_ticket_fresh_until_the_apply_ends() { :; }; authenticate_sudo_once' _ "$sudo_session_lib" "$1"
}

readonly escape=$'\033'

bar_colors_found_in_the_colored_table() {
  local text code
  text="$(colored_terminal_text_after_an_apply_with_timed_steps)"
  for code in 78 203; do
    [[ $text == *"${escape}[38;5;${code}m▬"* ]] && printf '%s\n' "$code"
  done
}

percentage_and_description_colors_in_the_colored_table() {
  local text pct description
  text="$(colored_terminal_text_after_an_apply_with_timed_steps)"
  pct="$(sed -nE "s/.*$escape\[([0-9;]*)m +[0-9]+%.*/\1/p" <<<"$text" | head -1)"
  description="$(sed -nE "s/.*$escape\[([0-9;]*)mplugins.*/\1/p" <<<"$text" | head -1)"
  printf '%s %s\n' "$pct" "$description"
}

lines_that_frame_the_slowest_steps_table_in_the_log() {
  local case_folder
  case_folder="$(mktemp -d "$scratch_folder/case.XXXXXX")"
  install_chezmoi_stand_in_that_prints "$case_folder" "$steps_with_times"
  run_logged_apply_with_stand_in "$case_folder"
  sed -n '/^Slowest steps$/,/^finished: /p' "$case_folder/logs/latest.apply.log" | grep -c '^─'
}

readonly indented_installer_errors=$'verify FAILED, 2 problem(s):\n  PermitRootLogin is yes\n  - PasswordAuthentication is yes\n+ a line that starts with a plus'
readonly diff_of_a_secret_file=$'diff --git a/.env b/.env\nindex 111..222 100600\n--- a/.env\n+++ b/.env\n@@ -1,3 +1,3 @@ NEIGHBOUR_KEY=leaked\n TOKEN_A=keep\n-TOKEN_B=old\n+TOKEN_B=new\n TOKEN_C=keep'
readonly diff_removing_a_line_that_looks_like_a_file_header=$'--- a/notes\n+++ b/notes\n@@ -1,2 +1 @@\n--- a secret rule\n kept'
readonly one_line_diff_whose_header_gives_no_counts=$'--- a/.env\n+++ b/.env\n@@ -1 +1 @@\n-TOKEN=old\n+TOKEN=new\ndone'
readonly prompt_the_terminal_redrew_then_erased=$'age\r\n\rUnlock vault: \033[7mp\033[0massword\033[K\rUnlock vault: \033[7mp\033[0massword\033[K\r\033[2K\r\r\ngpg\r'

expect 'indented output outside a diff is kept' \
  "$(log_of_an_apply_that_prints "$indented_installer_errors")" \
  "$indented_installer_errors"

expect 'the lines of a diff hunk are withheld and its path is kept' \
  "$(log_of_an_apply_that_prints "$diff_of_a_secret_file")" \
  $'diff --git a/.env b/.env\nindex 111..222 100600\n--- a/.env\n+++ b/.env\n@@ -1,3 +1,3 @@\n    [4 content line(s) withheld]'

expect 'no file content follows a hunk header' \
  "$(log_of_an_apply_that_prints "$diff_of_a_secret_file" | grep -c 'leaked\|TOKEN')" \
  '0'

expect 'indented output right after a hunk is kept' \
  "$(log_of_an_apply_that_prints "$diff_of_a_secret_file"$'\n  cargo failed with exit code 101' | tail -1)" \
  '  cargo failed with exit code 101'

expect 'a removed line that looks like a file header is withheld' \
  "$(log_of_an_apply_that_prints "$diff_removing_a_line_that_looks_like_a_file_header" | tail -1)" \
  '    [2 content line(s) withheld]'

expect 'a one-line change, whose header leaves out the counts, is withheld' \
  "$(log_of_an_apply_that_prints "$one_line_diff_whose_header_gives_no_counts" | tail -3)" \
  $'@@ -1 +1 @@\n    [2 content line(s) withheld]\ndone'

expect 'a prompt the terminal redrew is logged once' \
  "$(log_of_an_apply_that_prints "$prompt_the_terminal_redrew_then_erased")" \
  $'age\nUnlock vault: password\ngpg'

expect 'an apply that exits 0 without running its hook is logged as failed' \
  "$(last_log_lines_of_an_apply_that_exits_0_without_running_its_hook)" \
  $'exit_code:  1\nresult:     FAILED\nreason:     chezmoi exited 0 without running its apply hook: a prompt was cancelled, or chezmoi init has not yet added the hook to the config'

expect 'an apply that runs its hook is logged as OK' \
  "$(result_of_an_apply_that_runs_its_hook)" \
  'result:     OK'

expect 'a step header in the log shows the seconds since the apply began' \
  "$(header_the_log_holds_for_a_step)" \
  'age ── encryption key [at Ns]'

expect 'a step header shows the seconds since the start time it was given' \
  "$(header_printed_with_the_start_time "$(($(date +%s) - 100))")" \
  'age ── encryption key [at Ns]'

expect 'a step header has no time when nothing gave a start time' \
  "$(header_printed_without_a_start_time)" \
  'age ── encryption key'

expect 'the slowest steps table lists the step that took longest first' \
  "$(step_names_in_the_slowest_steps_table_of_the_log)" \
  $'nvim plugins\nage key'

expect 'no table is logged when no step header has a time' \
  "$(log_of_an_apply_that_prints "$indented_installer_errors" | grep -c 'Slowest steps')" \
  '0'

expect 'the slowest steps table also prints when the apply ends' \
  "$(terminal_text_after_an_apply_with_timed_steps | grep -c 'Slowest steps')" \
  '1'

expect 'the time column keeps one width when the total has more digits than the steps' \
  "$(widths_of_the_time_column_in_the_slowest_steps_table)" \
  '1'

expect 'a rule sits above the rows and above the total of the slowest steps table' \
  "$(lines_that_frame_the_slowest_steps_table_in_the_log)" \
  '2'

expect 'the slowest bar ends red and every bar starts green' \
  "$(bar_colors_found_in_the_colored_table)" \
  $'78\n203'

expect 'the percentage has a different color from the description' \
  "$(percentage_and_description_colors_in_the_colored_table)" \
  '38;5;109 2'

expect 'a step does not count the time its password prompt waited' \
  "$(step_names_in_the_table_after_a_password_wait)" \
  $'nvim plugins\nage key'

expect 'the table gives the time spent at the password prompt' \
  "$(password_wait_line_of_the_table "$steps_with_a_password_wait")" \
  '8s  at the password prompt'

expect 'the table says nothing about a password prompt when no step waited' \
  "$(password_wait_line_of_the_table "$steps_with_times")" \
  ''

expect 'authenticating sudo reports how long the password took' \
  "$(what_authenticating_sudo_prints_when_sudo_takes 2 | sed -E 's/^waited [23]s /waited Ns /')" \
  'waited Ns for the password'

expect 'authenticating sudo is quiet when sudo answers at once' \
  "$(what_authenticating_sudo_prints_when_sudo_takes 0)" \
  ''

rm -rf "$scratch_folder"
((failures == 0))

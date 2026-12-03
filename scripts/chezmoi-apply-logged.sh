#!/usr/bin/env bash

set -uo pipefail

log_folder="${CHEZMOI_APPLY_LOG_DIR:-$HOME/.local/state/chezmoi-apply}"
repo_root="$(cd -- "${BASH_SOURCE[0]%/*}/.." && pwd)"
timestamp="$(date -u +"%Y-%m-%dT%H-%M-%SZ")"
log="$log_folder/$timestamp.apply.log"
latest_log_link="$log_folder/latest.apply.log"
apply_completed_file="$log_folder/.$timestamp.apply-completed"

readonly diff_block_header_regex='^@@ -[0-9]+(,([0-9]+))? \+[0-9]+(,([0-9]+))? @@'
readonly remove_terminal_escape_code_regex=$'\033\\[[0-9;?]*[a-zA-Z]'
readonly blank_redraws_at_line_end_regex=$'(\r[[:space:]]*)+$'
readonly redraws_the_terminal_overwrote_regex=$'.*\r'
readonly slowest_steps_to_show=5
readonly slowest_steps_bar_width=24

chezmoi_apply_output_temp_file=""
apply_status=0
failure_reason=""
old_lines_left_in_diff_block=0
new_lines_left_in_diff_block=0
redacted_line_count=0
apply_started_at=0
apply_seconds=0
slowest_steps_table=""

create_owner_only_log_folder() {
  mkdir -p "$log_folder"
  chmod 700 "$log_folder"
}

create_private_log() {
  (umask 077 && : >"$log")
}

create_chezmoi_apply_output_temp_file() {
  chezmoi_apply_output_temp_file="$(mktemp "$log_folder/.$timestamp.raw.XXXXXX")"
}

guarantee_temp_file_is_deleted_on_exit() {
  trap 'rm -f "$chezmoi_apply_output_temp_file" "$apply_completed_file"' EXIT INT TERM
}

tell_the_apply_hook_where_to_record_completion() {
  export CHEZMOI_APPLY_COMPLETED_FILE="$apply_completed_file"
}

check_apply_completed() {
  [[ -e $apply_completed_file ]]
}

write_to_log() {
  printf '%s\n' "$1" >>"$log"
}

get_current_time() {
  date -u +"%Y-%m-%dT%H:%M:%SZ"
}

get_git_commit() {
  git -C "$repo_root" rev-parse --short HEAD 2>/dev/null || printf 'unknown'
}

get_git_branch() {
  git -C "$repo_root" rev-parse --abbrev-ref HEAD 2>/dev/null || printf 'unknown'
}

write_log_header() {
  write_to_log "chezmoi apply"
  write_to_log "started:    $(get_current_time)"
  write_to_log "repo:       $repo_root"
  write_to_log "git HEAD:   $(get_git_commit)"
  write_to_log "git branch: $(get_git_branch)"
  write_to_log ""
  write_to_log "apply output:"
}

check_output_goes_to_a_terminal() {
  [[ -t 1 ]]
}

run_apply_in_terminal() {
  script -q "$chezmoi_apply_output_temp_file" chezmoi apply
  apply_status=$?
}

run_apply_through_a_pipe() {
  chezmoi apply 2>&1 | tee "$chezmoi_apply_output_temp_file"
  apply_status=${PIPESTATUS[0]}
}

run_apply_and_capture_its_output() {
  if check_output_goes_to_a_terminal; then
    run_apply_in_terminal
  else
    run_apply_through_a_pipe
  fi
}

check_inside_diff_block() {
  ((old_lines_left_in_diff_block > 0 || new_lines_left_in_diff_block > 0))
}

check_line_starts_diff_block() {
  [[ $1 =~ $diff_block_header_regex ]]
}

check_line_looks_like_file_content() {
  case $1 in
    '' | ' '* | '-'* | '+'* | \\*) return 0 ;;
    *) return 1 ;;
  esac
}

check_line_is_file_content() {
  check_inside_diff_block && check_line_looks_like_file_content "$1"
}

start_diff_block() {
  local header=$1 count_when_omitted=1
  [[ $header =~ $diff_block_header_regex ]]
  old_lines_left_in_diff_block=${BASH_REMATCH[2]:-$count_when_omitted}
  new_lines_left_in_diff_block=${BASH_REMATCH[4]:-$count_when_omitted}
}

end_diff_block() {
  old_lines_left_in_diff_block=0
  new_lines_left_in_diff_block=0
}

count_line_of_diff_block() {
  case $1 in
    '' | ' '*) ((old_lines_left_in_diff_block--, new_lines_left_in_diff_block--)) ;;
    '-'*) ((old_lines_left_in_diff_block--)) ;;
    '+'*) ((new_lines_left_in_diff_block--)) ;;
  esac
}

track_position_in_diff_block() {
  local line=$1
  if check_line_is_file_content "$line"; then
    count_line_of_diff_block "$line"
  elif check_line_starts_diff_block "$line"; then
    start_diff_block "$line"
  else
    end_diff_block
  fi
}

get_line_without_file_content() {
  local line=$1
  if [[ $line =~ $diff_block_header_regex ]]; then
    printf '%s' "${BASH_REMATCH[0]}"
  else
    printf '%s' "$line"
  fi
}

count_redacted_line() {
  ((redacted_line_count++))
}

check_lines_were_redacted() {
  ((redacted_line_count > 0))
}

write_redacted_line_count() {
  if check_lines_were_redacted; then
    write_to_log "    [$redacted_line_count content line(s) withheld]"
    redacted_line_count=0
  fi
}

redact_line() {
  local line=$1
  if check_line_is_file_content "$line"; then
    count_redacted_line
  else
    write_redacted_line_count
    write_to_log "$(get_line_without_file_content "$line")"
  fi
  track_position_in_diff_block "$line"
}

filter_terminal_escape_codes_from_output() {
  sed -E "s/$remove_terminal_escape_code_regex//g; s/$blank_redraws_at_line_end_regex//; s/$redraws_the_terminal_overwrote_regex//" "$chezmoi_apply_output_temp_file"
}

verify_last_line_gets_logged() {
  [[ -n $1 ]]
}

write_redacted_log() {
  local line
  while IFS= read -r line || verify_last_line_gets_logged "$line"; do
    redact_line "$line"
  done < <(filter_terminal_escape_codes_from_output)
  write_redacted_line_count
}

check_apply_succeeded() {
  ((apply_status == 0))
}

write_log_footer() {
  write_to_log ""
  write_to_log "finished:   $(get_current_time)"
  write_to_log "exit_code:  $apply_status"
  if check_apply_succeeded; then
    write_to_log "result:     OK"
  else
    write_to_log "result:     FAILED"
  fi
  if [[ -n $failure_reason ]]; then
    write_to_log "reason:     $failure_reason"
  fi
}

tell_the_steps_when_the_apply_began() {
  apply_started_at="$(date +%s)"
  export CHEZMOI_APPLY_STARTED_AT="$apply_started_at"
}

record_how_long_the_apply_took() {
  apply_seconds=$(($(date +%s) - apply_started_at))
}

# Each step header ends in "[at Ns]". A step lasts until the next header, and the last one until the apply ended.
# The argument is "color" for the terminal and anything else for the log.
print_slowest_steps_table() {
  filter_terminal_escape_codes_from_output | awk \
    -v style="$1" -v total="$apply_seconds" -v show="$slowest_steps_to_show" -v width="$slowest_steps_bar_width" '
    function paint(code, text) {
      return style == "color" ? "\033[" code "m" text "\033[0m" : text
    }
    function repeat(text, count,    out, i) {
      for (i = 0; i < count; i++) out = out text
      return out
    }
    function add(duration, tool, context) {
      rows++
      lasted[rows] = duration < 0 ? 0 : duration
      tools[rows] = tool
      contexts[rows] = context
      in_all += lasted[rows]
    }
    /^waited [0-9]+s for the password$/ {
      if (steps > 0) waited[steps] += $2 + 0
      next
    }
    match($0, / \[at [0-9]+s\]$/) {
      steps++
      began[steps] = substr($0, RSTART + 5, RLENGTH - 7) + 0
      label = substr($0, 1, RSTART - 1)
      separator = " ── "
      cut = index(label, separator)
      seen_tool[steps] = cut ? substr(label, 1, cut - 1) : label
      seen_context[steps] = cut ? substr(label, cut + length(separator)) : ""
      next
    }
    END {
      if (steps == 0) exit
      add(began[1], "startup", "templates and the vault")
      for (i = 1; i <= steps; i++) {
        add((i < steps ? began[i + 1] : total) - began[i] - waited[i], seen_tool[i], seen_context[i])
        total_waited += waited[i]
      }
      for (i = 1; i < rows; i++) {
        longest = i
        for (j = i + 1; j <= rows; j++) if (lasted[j] > lasted[longest]) longest = j
        swap = lasted[i]; lasted[i] = lasted[longest]; lasted[longest] = swap
        swap = tools[i]; tools[i] = tools[longest]; tools[longest] = swap
        swap = contexts[i]; contexts[i] = contexts[longest]; contexts[longest] = swap
      }
      if (lasted[1] < 1) exit
      split("78 114 185 221 209 203", stops, " ")
      for (i = 1; i <= rows && shown < show && lasted[i] >= 1; i++) {
        shown++
        if (length(tools[i]) > name_width) name_width = length(tools[i])
        if (length(contexts[i]) > context_width) context_width = length(contexts[i])
      }
      digits = length((in_all > total_waited ? in_all : total_waited) "")
      time_format = "%" digits "ds"
      rule = paint("38;5;238", repeat("─", 2 + digits + 2 + width + 2 + 4 + 2 + name_width + 2 + context_width))
      print paint("1;38;5;221", "Slowest steps")
      print rule
      for (i = 1; i <= shown; i++) {
        cells = int(lasted[i] * width / lasted[1] + 0.5)
        if (cells < 1) cells = 1
        bar = ""
        for (cell = 0; cell < cells; cell++) {
          bar_end_color = stops[int(cell * 6 / width) + 1]
          bar = bar paint("38;5;" bar_end_color, "▬")
        }
        printf "  %s  %s%s  %s  %s  %s\n", \
          paint("1", sprintf(time_format, lasted[i])), \
          bar, repeat(" ", width - cells), \
          paint("38;5;109", sprintf("%3d%%", int(lasted[i] * 100 / in_all + 0.5))), \
          paint("1;38;5;" bar_end_color, tools[i] repeat(" ", name_width - length(tools[i]))), \
          paint("2", contexts[i])
      }
      print rule
      printf "  %s  %s\n", paint("2", sprintf(time_format, in_all)), paint("2", "in all")
      if (total_waited >= 1) printf "  %s  %s\n", paint("2", sprintf(time_format, total_waited)), paint("2", "at the password prompt")
    }'
}

build_slowest_steps_table() {
  slowest_steps_table="$(print_slowest_steps_table plain)"
}

write_slowest_steps_to_log() {
  [[ -n $slowest_steps_table ]] || return 0
  write_to_log ""
  write_to_log "$slowest_steps_table"
}

fail_an_apply_that_stopped_early() {
  if check_apply_succeeded && ! check_apply_completed; then
    apply_status=1
    failure_reason="chezmoi exited 0 without running its apply hook: a prompt was cancelled, or chezmoi init has not yet added the hook to the config"
  fi
}

point_latest_log_link_at_this_log() {
  ln -sfn "$log" "$latest_log_link"
}

print_slowest_steps_to_the_terminal() {
  [[ -n $slowest_steps_table ]] || return 0
  local style=plain
  [[ -t 2 && -z ${NO_COLOR:-} ]] && style=color
  printf '\n%s\n' "$(print_slowest_steps_table "$style")" >&2
}

tell_the_user_where_the_log_is() {
  print_slowest_steps_to_the_terminal
  printf '\napply exit %d, log: %s\n' "$apply_status" "$latest_log_link" >&2
}

main() {
  create_owner_only_log_folder
  create_private_log
  create_chezmoi_apply_output_temp_file
  guarantee_temp_file_is_deleted_on_exit

  tell_the_apply_hook_where_to_record_completion
  tell_the_steps_when_the_apply_began
  write_log_header
  run_apply_and_capture_its_output
  record_how_long_the_apply_took
  fail_an_apply_that_stopped_early
  write_redacted_log
  build_slowest_steps_table
  write_slowest_steps_to_log
  write_log_footer

  point_latest_log_link_at_this_log
  tell_the_user_where_the_log_is
  exit "$apply_status"
}

main "$@"

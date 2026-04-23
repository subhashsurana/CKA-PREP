#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
SCRIPT_NAME="$(basename "$0")"

QUESTION_DIRS=()

refresh_question_dirs() {
  mapfile -t QUESTION_DIRS < <(find "$ROOT_DIR" -maxdepth 1 -type d -name 'Question-*' | sort -V)
}

question_number() {
  local dir="$1"
  basename "$dir" | cut -d- -f2
}

find_question_dir_by_number() {
  local number="$1"
  local dir

  refresh_question_dirs
  for dir in "${QUESTION_DIRS[@]}"; do
    if [[ "$(question_number "$dir")" == "$number" ]]; then
      printf '%s\n' "$dir"
      return 0
    fi
  done

  return 1
}

find_first_file() {
  local dir="$1"
  shift
  local name

  for name in "$@"; do
    if [[ -f "$dir/$name" ]]; then
      printf '%s\n' "$dir/$name"
      return 0
    fi
  done

  return 1
}

question_prompt_file() {
  find_first_file "$1" "Question.bash" "Questions.bash"
}

question_setup_file() {
  find_first_file "$1" "LabSetUp.bash"
}

question_validate_file() {
  find_first_file "$1" "validate.sh"
}

question_notes_file() {
  find_first_file "$1" "SolutionNotes.bash"
}

normalize_comment_line() {
  local line="$1"
  line="${line%$'\r'}"
  line="${line#\#}"
  line="${line# }"
  printf '%s\n' "$line"
}

question_title() {
  local dir="$1"
  local prompt line cleaned

  if ! prompt="$(question_prompt_file "$dir" 2>/dev/null)"; then
    basename "$dir"
    return 0
  fi

  while IFS= read -r line; do
    cleaned="$(normalize_comment_line "$line")"
    [[ -z "$cleaned" ]] && continue

    case "$cleaned" in
      Question|Question:|Questions|Questions:|Task|Task:|Tasks|Tasks:|Video\ Link|Video\ Link:|Video\ link|Video\ link:)
        continue
        ;;
    esac

    printf '%s\n' "$cleaned"
    return 0
  done < "$prompt"

  basename "$dir"
}

clear_screen() {
  if [[ -t 1 ]]; then
    clear || true
  fi
}

pause() {
  if [[ -t 0 ]]; then
    printf '\nPress Enter to continue...'
    read -r _
  fi
}

print_banner() {
  printf 'CKA Prep TUI\n'
  printf '============\n\n'
}

status_label() {
  local file="$1"

  if [[ -z "$file" ]]; then
    printf '%s\n' "missing"
    return 0
  fi

  if [[ ! -s "$file" ]]; then
    printf '%s\n' "empty ($(basename "$file"))"
    return 0
  fi

  printf '%s\n' "$(basename "$file")"
}

ensure_file_executable() {
  local file="$1"
  [[ -f "$file" ]] || return 0
  chmod +x "$file"
}

ensure_question_permissions() {
  local dir="$1"
  local file

  while IFS= read -r -d '' file; do
    ensure_file_executable "$file"
  done < <(find "$dir" -maxdepth 1 -type f \( -name '*.sh' -o -name '*.bash' \) -print0)
}

ensure_repo_permissions() {
  local dir

  refresh_question_dirs
  for dir in "${QUESTION_DIRS[@]}"; do
    ensure_question_permissions "$dir"
  done
  ensure_file_executable "$ROOT_DIR/$SCRIPT_NAME"
}

show_file() {
  local file="$1"

  if [[ -z "$file" || ! -f "$file" ]]; then
    printf 'File not found.\n'
    return 1
  fi

  if [[ ! -s "$file" ]]; then
    printf '%s is empty.\n' "$(basename "$file")"
    return 0
  fi

  if [[ -t 1 ]] && command -v less >/dev/null 2>&1; then
    less "$file"
  else
    cat "$file"
  fi
}

run_script() {
  local file="$1"
  local dir base

  if [[ -z "$file" || ! -f "$file" ]]; then
    printf 'Script not found.\n'
    return 1
  fi

  if [[ ! -s "$file" ]]; then
    printf '%s is empty and cannot be executed.\n' "$(basename "$file")"
    return 1
  fi

  ensure_file_executable "$file"
  dir="$(dirname "$file")"
  base="$(basename "$file")"

  printf 'Running %s/%s\n\n' "$(basename "$dir")" "$base"
  (
    cd "$dir"
    "./$base"
  )
}

list_questions() {
  local dir

  refresh_question_dirs
  for dir in "${QUESTION_DIRS[@]}"; do
    printf '%s: %s\n' "$(question_number "$dir")" "$(question_title "$dir")"
  done
}

usage() {
  cat <<EOF
Usage:
  ./$SCRIPT_NAME
  ./$SCRIPT_NAME --list
  ./$SCRIPT_NAME --question <number> --action <show|setup|validate|notes|chmod>

Behavior:
  - Interactive mode opens the TUI.
  - Execution actions automatically run chmod +x on the target script first.
  - The repo can contain either Question.bash or Questions.bash; both are supported.
EOF
}

perform_action() {
  local dir="$1"
  local action="$2"
  local file=""

  case "$action" in
    show)
      file="$(question_prompt_file "$dir" 2>/dev/null || true)"
      show_file "$file"
      ;;
    setup)
      file="$(question_setup_file "$dir" 2>/dev/null || true)"
      run_script "$file"
      ;;
    validate)
      file="$(question_validate_file "$dir" 2>/dev/null || true)"
      run_script "$file"
      ;;
    notes)
      file="$(question_notes_file "$dir" 2>/dev/null || true)"
      show_file "$file"
      ;;
    chmod)
      ensure_question_permissions "$dir"
      printf 'Enabled execute bits in %s\n' "$(basename "$dir")"
      ;;
    *)
      printf 'Unknown action: %s\n' "$action" >&2
      return 1
      ;;
  esac
}

question_menu() {
  local dir="$1"
  local choice

  while true; do
    clear_screen
    print_banner
    printf '%s\n' "$(basename "$dir")"
    printf '%s\n\n' "$(question_title "$dir")"
    printf '1. View question      [%s]\n' "$(status_label "$(question_prompt_file "$dir" 2>/dev/null || true)")"
    printf '2. Run setup          [%s]\n' "$(status_label "$(question_setup_file "$dir" 2>/dev/null || true)")"
    printf '3. Run validate       [%s]\n' "$(status_label "$(question_validate_file "$dir" 2>/dev/null || true)")"
    printf '4. View solution      [%s]\n' "$(status_label "$(question_notes_file "$dir" 2>/dev/null || true)")"
    printf '5. Enable chmod +x    [all scripts in this question]\n'
    printf 'b. Back\n\n'
    printf 'Select an action: '
    read -r choice

    case "$choice" in
      1)
        clear_screen
        print_banner
        perform_action "$dir" "show" || true
        pause
        ;;
      2)
        clear_screen
        print_banner
        perform_action "$dir" "setup" || true
        pause
        ;;
      3)
        clear_screen
        print_banner
        perform_action "$dir" "validate" || true
        pause
        ;;
      4)
        clear_screen
        print_banner
        perform_action "$dir" "notes" || true
        pause
        ;;
      5)
        perform_action "$dir" "chmod"
        pause
        ;;
      b|B)
        return 0
        ;;
      *)
        printf 'Invalid selection.\n'
        pause
        ;;
    esac
  done
}

main_menu() {
  local selection dir

  ensure_repo_permissions

  while true; do
    clear_screen
    print_banner
    printf 'Questions\n\n'
    list_questions
    printf '\n'
    printf '[number] open question\n'
    printf 'a        enable chmod +x across the repo\n'
    printf 'q        quit\n\n'
    printf 'Select a question: '
    read -r selection

    case "$selection" in
      q|Q)
        exit 0
        ;;
      a|A)
        ensure_repo_permissions
        printf 'Enabled execute bits for the launcher and all question scripts.\n'
        pause
        ;;
      *)
        if [[ "$selection" =~ ^[0-9]+$ ]]; then
          if dir="$(find_question_dir_by_number "$selection" 2>/dev/null)"; then
            question_menu "$dir"
          else
            printf 'Question %s was not found.\n' "$selection"
            pause
          fi
        else
          printf 'Invalid selection.\n'
          pause
        fi
        ;;
    esac
  done
}

QUESTION_ARG=""
ACTION_ARG=""
LIST_ONLY=0

while [[ $# -gt 0 ]]; do
  case "$1" in
    --list)
      LIST_ONLY=1
      shift
      ;;
    --question)
      QUESTION_ARG="${2:-}"
      shift 2
      ;;
    --action)
      ACTION_ARG="${2:-}"
      shift 2
      ;;
    -h|--help)
      usage
      exit 0
      ;;
    *)
      usage >&2
      exit 1
      ;;
  esac
done

if [[ "$LIST_ONLY" -eq 1 ]]; then
  list_questions
  exit 0
fi

if [[ -n "$QUESTION_ARG" || -n "$ACTION_ARG" ]]; then
  if [[ -z "$QUESTION_ARG" || -z "$ACTION_ARG" ]]; then
    usage >&2
    exit 1
  fi

  if ! QUESTION_DIR="$(find_question_dir_by_number "$QUESTION_ARG" 2>/dev/null)"; then
    printf 'Question %s was not found.\n' "$QUESTION_ARG" >&2
    exit 1
  fi

  perform_action "$QUESTION_DIR" "$ACTION_ARG"
  exit 0
fi

main_menu

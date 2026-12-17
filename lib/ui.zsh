# UI helpers. Use gum when installed, fall back to plain prompts otherwise.
# All messages go to stderr so functions can be used inside $(...).

has() { command -v "$1" &>/dev/null }

ui_banner() {
  if has gum; then
    gum style --border rounded --border-foreground 212 --foreground 212 \
      --padding "0 2" --margin "1 0" --bold "$1" "$2" >&2
  else
    print -P "\n%B%F{magenta}$1%f%b  $2\n" >&2
  fi
}

ui_section() {
  if has gum; then
    gum style --foreground 212 --bold --margin "1 0 0 0" "== $1" >&2
  else
    print -P "\n%B%F{magenta}== $1%f%b" >&2
  fi
}

ui_info() { print -nP "%F{cyan}info %f " >&2; print -r -- "$1" >&2 }
ui_ok() { print -nP "%F{green}done %f " >&2; print -r -- "$1" >&2 }
ui_warn() { print -nP "%F{yellow}warn %f " >&2; print -r -- "$1" >&2 }
ui_err() { print -nP "%F{red}error%f " >&2; print -r -- "$1" >&2 }
ui_die()  { ui_err "$1"; exit 1 }

# ui_input <header> [initial value]
ui_input() {
  if has gum; then
    gum input --header "$1" --value "${2:-}" --width 80 --char-limit 200
  else
    local ans
    print -r -- "$1" >&2
    [[ -n ${2:-} ]] && print -r -- "  (Enter keeps: $2)" >&2
    read -r "ans?> " || return 1
    print -r -- "${ans:-${2:-}}"
  fi
}

# ui_write <header>  (multi-line text)
ui_write() {
  if has gum; then
    gum write --header "$1  (Ctrl+D or Esc to finish)" --width 90 --height 10 \
      --placeholder "e.g. A terminal app that tracks my study sessions and shows weekly charts..."
  else
    print -r -- "$1  (finish with an empty line)" >&2
    local line out=""
    while read -r "line?> "; do
      [[ -z $line ]] && break
      out+="$line"$'\n'
    done
    print -r -- "${out%$'\n'}"
  fi
}

# ui_confirm <question>   default yes
ui_confirm() {
  if has gum; then
    gum confirm "$1"
  else
    local ans
    read -r "ans?$1 [Y/n] " || return 1   # no input (EOF / not a terminal) means no
    [[ -z $ans || $ans == [yY]* ]]
  fi
}

# ui_choose <header> <option>...
ui_choose() {
  local header=$1; shift
  if has gum; then
    gum choose --header "$header" -- "$@"
  else
    print -r -- "$header" | cat >&2
    printf '%s\n' "$@" | fzf --reverse --height=40% --prompt="> " --header="$header"
  fi
}

# ui_spin <title> <command...>
ui_spin() {
  local title=$1; shift
  if has gum; then
    gum spin --spinner dot --title "$title" -- "$@"
  else
    ui_info "$title"
    "$@"
  fi
}

# ui_markdown <file>
ui_markdown() {
  if has glow; then
    glow -s auto -w 90 "$1" >&2
  else
    cat "$1" >&2
  fi
}

# ui_step <why> <command...>
# Teach mode: explain a command, show it, ask before running it.
# Returns the command's status, or 2 when skipped.
ui_step() {
  local why=$1; shift
  print >&2
  print -P "%F{244}why:%f  $why" >&2
  print -P "%F{244}cmd:%f  %B\$ ${(j: :)${(q-)@}}%b" >&2
  local ans
  ans=$(ui_choose "Run this command?" "Run" "Skip") || return 2
  [[ $ans == Run ]] || { ui_info "Skipped."; return 2 }
  "$@"
}

first_sentence() {
  local s=${1//$'\n'/ }
  s=${s%%[.!?]*}
  print -r -- "${s[1,120]}"
}

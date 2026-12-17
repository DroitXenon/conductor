# Dependency checks.

typeset -ga AVAILABLE_AGENTS=()
typeset -gA AGENT_LABELS=(
  claude  "Claude Code (Claude Pro)"
  codex   "Codex (ChatGPT Plus)"
  copilot "GitHub Copilot CLI (Education)"
  agy     "Antigravity CLI (Gemini AI Pro)"
)

# deps_check [--quiet|--verbose]
deps_check() {
  local mode=${1:-normal}
  local -a required=(git gh tmux fzf) installable=(gum glow) missing=() want=()
  local t

  for t in $required; do has $t || missing+=$t; done
  if (( $#missing )); then
    ui_err "Required tools missing: ${(j:, :)missing}"
    if has brew && ui_confirm "Install them now with: brew install ${(j: :)missing}?"; then
      brew install $missing || return 1
    else
      return 1
    fi
  fi

  local skip_file=$CONFIG_DIR/skip-install
  local -a skipped=()
  [[ -r $skip_file ]] && skipped=( ${(f)"$(<$skip_file)"} )
  for t in $installable; do
    has $t && continue
    [[ $mode != --verbose ]] && (( ${skipped[(Ie)$t]} )) && continue
    want+=$t
  done
  if (( $#want )) && has brew; then
    local why="gum gives conductor its menus, prompts and spinners; glow renders Markdown guides nicely."
    ui_info "Optional tools not installed: ${(j:, :)want}. $why"
    if ui_confirm "Install with: brew install ${(j: :)want}?"; then
      brew install $want
    else
      mkdir -p $CONFIG_DIR && print -rl -- ${(u)skipped} $want > $skip_file
      ui_info "OK, using plain prompts. Run 'conductor doctor' to be asked again."
    fi
  fi

  AVAILABLE_AGENTS=()
  for t in $AGENT_CLIS; do has $t && AVAILABLE_AGENTS+=$t; done
  (( $#AVAILABLE_AGENTS )) || ui_warn "No AI agent CLIs found (claude, codex, copilot, agy)."

  if [[ $mode == --verbose ]]; then
    ui_section "Tools"
    for t in $required gum glow lazygit; do
      if has $t; then print -P "  %F{green}[ok]%f      $t" >&2
      else print -P "  %F{red}[missing]%f $t" >&2; fi
    done
    ui_section "AI agents"
    for t in $AGENT_CLIS; do
      if has $t; then print -P "  %F{green}[ok]%f      ${(r:8:)t} $AGENT_LABELS[$t]" >&2
      else print -P "  %F{red}[missing]%f ${(r:8:)t} $AGENT_LABELS[$t]" >&2; fi
    done
    ui_section "GitHub"
    if gh auth status &>/dev/null; then
      print -P "  %F{green}[ok]%f      logged in as $(gh api user -q .login 2>/dev/null)" >&2
    else
      print -P "  %F{yellow}[no]%f      not logged in (conductor will walk you through 'gh auth login')" >&2
    fi
    print -P "\n  projects dir: $PROJECTS_DIR" >&2
  fi
  return 0
}

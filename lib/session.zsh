# tmux session with all agents.
#
#   window "agents":  claude | codex
#                     -------+--------
#                     copilot | agy
#   window "git":     lazygit
#   window "shell":   plain shell

typeset -g KICKOFF_PROMPT="Read AGENTS.md and docs/idea.md. Propose a tech stack and a step-by-step plan for the first milestone. Ask me questions before deciding anything important. Do not write code yet."

# session_build <session> <dir> <kickoff yes|no>
session_build() {
  local s=$1 dir=$2 kickoff=$3
  local -a agents=( $AVAILABLE_AGENTS )
  local cols=$(tput cols 2>/dev/null || echo 200) lines=$(tput lines 2>/dev/null || echo 50)

  tmux new-session -d -s $s -n agents -c $dir -x $cols -y $lines || return 1
  tmux set-option -t $s pane-border-status top
  tmux set-option -t $s pane-border-format " #{pane_index}: #{pane_title} "
  tmux set-option -w -t ${s}:agents allow-set-title off 2>/dev/null

  (( $#agents )) || agents=(shell)
  local i a cmd
  for (( i = 1; i <= $#agents; i++ )); do
    a=$agents[i]
    (( i > 1 )) && tmux split-window -t ${s}:agents -c $dir
    tmux select-layout -t ${s}:agents tiled >/dev/null
    tmux select-pane -t ${s}:agents -T "$a${AGENT_LABELS[$a]:+  ($AGENT_LABELS[$a])}"
    cmd=$a
    if [[ $a == claude && $kickoff == yes ]]; then
      cmd="claude --permission-mode plan ${(q)KICKOFF_PROMPT}"
    fi
    [[ $a == shell ]] || tmux send-keys -t ${s}:agents "$cmd" C-m
  done
  tmux select-layout -t ${s}:agents tiled >/dev/null

  tmux new-window -d -t $s -n git -c $dir
  has lazygit && tmux send-keys -t ${s}:git lazygit C-m
  tmux new-window -d -t $s -n shell -c $dir

  tmux select-window -t ${s}:agents
  tmux select-pane -t ${s}:agents.0
}

# session_open <name> <dir> <kickoff yes|no>
session_open() {
  local name=$1 dir=$2 kickoff=${3:-no}
  local s=${name//[.:]/-}
  ui_section "Opening agents"
  if tmux has-session -t "=$s" 2>/dev/null; then
    ui_info "tmux session '$s' already exists, attaching."
  else
    session_build $s $dir $kickoff || { ui_err "Could not start tmux."; return 1 }
    ui_ok "tmux session '$s': agents (${(j:, :)AVAILABLE_AGENTS}), git (lazygit), shell"
  fi
  ui_info "tmux keys: Ctrl+b then arrows = move between panes, Ctrl+b z = zoom pane, Ctrl+b n = next window, Ctrl+b d = detach."
  [[ -n ${CONDUCTOR_NO_ATTACH:-} ]] && return 0
  if [[ -n ${TMUX:-} ]]; then
    tmux switch-client -t "=$s"
  else
    tmux attach-session -t "=$s"
  fi
}

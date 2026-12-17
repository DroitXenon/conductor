# GitHub linking: create the repo with gh and push.

# github_flow <name> <desc> <dir>
github_flow() {
  local name=$1 desc=$2 dir=$3
  ui_section "GitHub"

  if ! gh auth status &>/dev/null; then
    ui_warn "gh is not logged in. Run 'gh auth login', then 'conductor open $name' to link it."
    return 0
  fi
  local owner=$(gh api user -q .login 2>/dev/null)

  if gh repo view "$owner/$name" &>/dev/null; then
    ui_warn "github.com/$owner/$name already exists; adding it as origin without pushing."
    git -C $dir remote add origin "https://github.com/$owner/$name.git" && ui_ok "origin -> $owner/$name"
    return 0
  fi

  local vis
  vis=$(ui_choose "Create github.com/$owner/$name?" "private" "public" "skip") || return 0
  [[ $vis == skip ]] && { ui_info "Skipped. 'conductor open $name' will offer it again."; return 0 }

  local -a cmd=(gh repo create "$name" --$vis --source "$dir" --remote origin --push)
  [[ -n $desc ]] && cmd+=(--description "$desc")
  if $cmd >/dev/null; then
    ui_ok "https://github.com/$owner/$name ($vis, pushed)"
  else
    ui_err "gh repo create failed (see above)."
  fi
}

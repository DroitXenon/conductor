# Guided GitHub linking ("teach mode"): every command is explained and confirmed.

# github_flow <name> <desc> <dir>
github_flow() {
  local name=$1 desc=$2 dir=$3
  ui_section "Link to GitHub"
  ui_markdown $CONDUCTOR_ROOT/templates/github-guide.md

  local go
  go=$(ui_choose "Link $name to GitHub now?" "Yes, walk me through it" "Skip for now") || return 0
  [[ $go == Yes* ]] || { ui_info "Skipped. Run 'conductor open $name' later to link it."; return 0 }

  # 1. Git identity (who your commits are from).
  if [[ -z $(git config --global user.name) || -z $(git config --global user.email) ]]; then
    ui_warn "Git does not know who you are yet."
    local gname gmail
    gname=$(ui_input "Your name for commits" "") || return 0
    gmail=$(ui_input "Your email for commits (use the one on your GitHub account)" "") || return 0
    ui_step "Tell git your name (stored in ~/.gitconfig, done once per computer)." \
      git config --global user.name "$gname"
    ui_step "Tell git your email so GitHub can link commits to your account." \
      git config --global user.email "$gmail"
  else
    ui_ok "git identity: $(git config --global user.name) <$(git config --global user.email)>"
  fi

  # 2. Log the gh CLI into GitHub.
  if gh auth status &>/dev/null; then
    ui_ok "gh is logged in as $(gh api user -q .login 2>/dev/null). (Done once per computer with 'gh auth login'.)"
  else
    ui_step "Log the GitHub CLI into your account. Choose GitHub.com, HTTPS, and 'Login with a web browser'. This also lets git push without passwords." \
      gh auth login || { ui_warn "Not logged in. Skipping GitHub."; return 0 }
  fi
  local owner=$(gh api user -q .login 2>/dev/null)

  # 3. Create the repo and push.
  if gh repo view "$owner/$name" &>/dev/null; then
    ui_warn "github.com/$owner/$name already exists, so conductor will not create it."
    ui_step "Point this folder at the existing repo ('origin' is the usual name for your main remote)." \
      git -C $dir remote add origin "https://github.com/$owner/$name.git"
    ui_info "Push when ready with: git push -u origin main"
    return 0
  fi

  local vis
  vis=$(ui_choose "Who can see the repo?" "private (only you and people you invite)" "public (anyone)") || return 0
  vis=${vis%% *}

  local -a cmd=(gh repo create "$name" --$vis --source "$dir" --remote origin --push)
  [[ -n $desc ]] && cmd+=(--description "$desc")
  ui_step "Create github.com/$owner/$name, add it as the 'origin' remote of this folder, and push your first commit." \
    $cmd || return 0

  ui_step "Show the remotes: 'fetch' and 'push' should both point at GitHub." \
    git -C $dir remote -v
  ui_ok "Linked: https://github.com/$owner/$name"
  ui_info "Daily loop: commit (lazygit: 'c'), then push (lazygit: 'P') or 'git push'."
}

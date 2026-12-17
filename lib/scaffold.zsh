# Project scaffolding.

# render <template> <name> <desc> <idea>  -> stdout
render() {
  local s=$(<$1)
  s=${s//'{{NAME}}'/$2}
  s=${s//'{{DESCRIPTION}}'/$3}
  s=${s//'{{IDEA}}'/$4}
  s=${s//'{{DATE}}'/$(date +%Y-%m-%d)}
  print -r -- "$s"
}

# scaffold_agent_files <name> <desc> <idea> <dir>
# Writes AGENTS.md and points every agent's instruction file at it. Never overwrites.
scaffold_agent_files() {
  local name=$1 desc=$2 idea=${3:-"(not recorded)"} dir=$4
  local T=$CONDUCTOR_ROOT/templates
  [[ -e $dir/AGENTS.md ]] || render $T/AGENTS.md.tmpl "$name" "$desc" "$idea" > $dir/AGENTS.md
  [[ -e $dir/CLAUDE.md ]] || ln -s AGENTS.md $dir/CLAUDE.md
  [[ -e $dir/GEMINI.md ]] || ln -s AGENTS.md $dir/GEMINI.md
  mkdir -p $dir/.github
  [[ -e $dir/.github/copilot-instructions.md ]] || ln -s ../AGENTS.md $dir/.github/copilot-instructions.md
  ui_ok "AGENTS.md (+ CLAUDE.md, GEMINI.md, .github/copilot-instructions.md -> AGENTS.md)"
}

# scaffold_project <name> <desc> <idea> <dir> <candidates.tsv>
scaffold_project() {
  local name=$1 desc=$2 idea=$3 dir=$4 cands=$5
  local T=$CONDUCTOR_ROOT/templates
  ui_section "Creating $dir"
  [[ -e $dir ]] && { ui_err "$dir already exists."; return 1 }
  mkdir -p $dir/docs || return 1

  git -C $dir init -q -b main || return 1
  ui_ok "git repository (branch main)"

  render $T/README.md.tmpl "$name" "$desc" "$idea" > $dir/README.md
  cp $T/gitignore $dir/.gitignore
  ui_ok "README.md, .gitignore"

  {
    print -r -- "# $name: original idea"
    print
    print -r -- "Captured by conductor on $(date +%Y-%m-%d)."
    print
    print -r -- "## Idea"
    print
    print -r -- "$idea"
    print
    print -r -- "## Description"
    print
    print -r -- "$desc"
    if [[ -s $cands ]]; then
      print
      print -r -- "## Name candidates"
      print
      print -r -- "| Name | Suggested by | Reason |"
      print -r -- "|---|---|---|"
      local n a r
      while IFS=$'\t' read -r n a r; do
        [[ -n $n ]] && print -r -- "| ${n}$([[ $n == $name ]] && print ' (chosen)') | $a | ${r//|/\\|} |"
      done < $cands
    fi
  } > $dir/docs/idea.md
  ui_ok "docs/idea.md (idea + all name candidates)"

  scaffold_agent_files "$name" "$desc" "$idea" "$dir"

  git -C $dir add -A
  if git -C $dir commit -q -m "Initial scaffold from conductor"; then
    ui_ok "first commit"
  else
    ui_warn "First commit failed (see the git error above, e.g. commit signing app not running)."
    ui_info "Fix it, then run: git -C ${(q)dir} commit -m 'Initial scaffold from conductor'"
    ui_confirm "Continue anyway?" || return 1
  fi
}

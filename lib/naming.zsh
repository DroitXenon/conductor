# Name brainstorming: ask every available AI in parallel, merge, let the user pick.

typeset -g NAMING_CHOICE="" NAMING_TMP=""

naming_prompt() {
  local idea=$1 feedback=$2 avoid=$3
  cat <<EOF
You are helping name a new software project.

Idea:
$idea

Suggest 8 short, memorable, easy-to-type names for this project. Each name will also be
used as the folder name and the GitHub repository name.
Rules: lowercase, kebab-case, only letters, digits and hyphens, at most 20 characters.
Output ONLY 8 lines, each exactly in this form:
name - short reason
No introduction, no numbering, no markdown, no extra text. Do not use tools or read files.
EOF
  [[ -n $feedback ]] && print -r -- $'\n'"Feedback from the user on earlier suggestions: $feedback"
  [[ -n $avoid ]] && print -r -- $'\n'"Do not repeat these earlier suggestions: $avoid"
}

# Internal (runs under the spinner): naming_run_agents <tmpdir> <agent>...
naming_run_agents() {
  local tmp=$1; shift
  local prompt=$(<$tmp/prompt.txt) a
  local -a pids=()
  cd $tmp || return 1
  for a in "$@"; do
    rm -f -- $a.out $a.err
    case $a in
      claude)  claude -p "$prompt" > claude.out 2> claude.err < /dev/null & ;;
      codex)   codex exec --skip-git-repo-check --color never -o $tmp/codex.out "$prompt" \
                 > codex.log 2> codex.err < /dev/null & ;;
      copilot) copilot -p "$prompt" -s --no-color > copilot.out 2> copilot.err < /dev/null & ;;
      agy)     agy -p "$prompt" > agy.out 2> agy.err < /dev/null & ;;
      *)       continue ;;
    esac
    pids+=$!
  done
  # Watchdog: stop any agent that takes longer than NAME_TIMEOUT seconds.
  ( sleep $NAME_TIMEOUT
    for p in $pids; do pkill -TERM -P $p; kill -TERM $p; done
  ) > /dev/null 2>&1 &
  local watchdog=$!
  for p in $pids; do wait $p 2>/dev/null; done
  pkill -P $watchdog 2>/dev/null; kill $watchdog 2>/dev/null
  return 0
}

# naming_parse <file> <agent>  -> lines "name<TAB>agent<TAB>reason"
naming_parse() {
  local file=$1 agent=$2 line
  [[ -r $file ]] || return 0
  while IFS= read -r line || [[ -n $line ]]; do
    line=${line//\*\*/}
    line=${line//\`/}
    line=${line//' — '/ - }
    line=${line//' – '/ - }
    line=${line##[[:space:]]#}
    line=${line##([-*+]|[0-9]##[.\)])[[:space:]]#}
    if [[ $line =~ '^([a-z0-9][a-z0-9-]{0,19})[[:space:]]+[-:][[:space:]]+(.+)$' ]]; then
      print -r -- "${match[1]}"$'\t'"$agent"$'\t'"${match[2]}"
    fi
  done < $file
}

# Internal (runs under the spinner): naming_check_repos <owner> <namesfile> <outfile>
naming_check_repos() {
  local owner=$1 names=$2 out=$3 n
  : > $out
  for n in ${(f)"$(<$names)"}; do
    ( gh repo view "$owner/$n" --json name &>/dev/null && print -r -- $n >> $out ) &
  done
  wait
}

# naming_flow <idea>   sets NAMING_CHOICE and NAMING_TMP
naming_flow() {
  local idea=$1 feedback="" avoid="" round=0
  NAMING_TMP=$(mktemp -d -t conductor) || return 1
  local tmp=$NAMING_TMP
  : > $tmp/all.tsv

  local owner=""
  gh auth status &>/dev/null && owner=$(gh api user -q .login 2>/dev/null)

  local -a agents=( $AVAILABLE_AGENTS )
  while true; do
    (( round++ ))
    ui_section "Brainstorming names (round $round)"
    naming_prompt "$idea" "$feedback" "$avoid" > $tmp/prompt.txt
    if (( $#agents )); then
      ui_spin "Asking ${(j:, :)agents} for names (up to ${NAME_TIMEOUT}s)..." \
        "$CONDUCTOR_BIN" _brainstorm "$tmp" $agents
    fi

    # Merge: name -> agents, first reason wins.
    local -A who=() why=()
    local -a order=()
    local a n ag rs count
    for a in $agents; do
      count=0
      while IFS=$'\t' read -r n ag rs; do
        [[ -z $n ]] && continue
        (( count++ ))
        print -r -- "$n"$'\t'"$ag"$'\t'"$rs" >> $tmp/all.tsv
        if [[ -z ${who[$n]:-} ]]; then order+=$n; who[$n]=$ag; why[$n]=$rs
        elif [[ ,${who[$n]}, != *,$ag,* ]]; then who[$n]+=",$ag"; fi
      done < <(naming_parse $tmp/$a.out $a)
      if (( count )); then ui_ok "${(r:8:)a} $count names"
      else ui_warn "${(r:8:)a} no usable answer (details: $tmp/$a.err)"; fi
    done
    avoid=${(j:, :)${(u)${(f)"$(cut -f1 $tmp/all.tsv)"}}}

    # Mark taken names.
    local -A taken=()
    for n in $order; do [[ -e $PROJECTS_DIR/$n ]] && taken[$n]="folder exists"; done
    if [[ -n $owner ]] && (( $#order )); then
      print -rl -- $order > $tmp/names.txt
      ui_spin "Checking GitHub for existing repos..." \
        "$CONDUCTOR_BIN" _check-repos "$owner" $tmp/names.txt $tmp/taken.txt
      for n in ${(f)"$(<$tmp/taken.txt)"}; do [[ -n $n ]] && taken[$n]="repo exists"; done
    fi

    # Pick.
    local OWN="> type my own name" REGEN="> regenerate with feedback" QUIT="> quit"
    local -a lines=()
    for n in $order; do
      local mark=""
      [[ -n ${taken[$n]:-} ]] && mark=$'\e[31m'"(${taken[$n]})"$'\e[0m '
      lines+="${(r:22:)n}"$'\e[36m'"${(r:24:)${:-[${who[$n]}]}}"$'\e[0m'"$mark${why[$n]}"
    done
    local pick
    pick=$(print -rl -- $lines "$OWN" "$REGEN" "$QUIT" | fzf --ansi --reverse --height=85% --border \
      --prompt="name> " --header="Pick a project name (Enter). Red = already taken.") || pick=$QUIT

    local name=""
    case $pick in
      "$QUIT") ui_info "Bye."; return 1 ;;
      "$REGEN")
        feedback=$(ui_input "What should change? (e.g. shorter, more playful, about music, avoid 'ai')" "") || feedback=""
        continue ;;
      "$OWN")
        name=$(ui_input "Your project name (lowercase, letters, digits, - . _)" "") || continue ;;
      *) name=${pick%% *} ;;
    esac

    name=${name:l}; name=${name//[[:space:]]##/-}
    if [[ ! $name =~ '^[a-z0-9][a-z0-9._-]*$' ]]; then
      ui_warn "'$name' is not a valid folder/repo name."; continue
    fi
    if [[ -e $PROJECTS_DIR/$name ]]; then
      ui_warn "$PROJECTS_DIR/$name already exists. Pick another name."; continue
    fi
    if [[ -n $owner ]] && gh repo view "$owner/$name" &>/dev/null; then
      ui_confirm "github.com/$owner/$name already exists. Use this name anyway (you will skip repo creation)?" || continue
    fi
    if ui_confirm "Use '$name'?"; then
      NAMING_CHOICE=$name
      return 0
    fi
  done
}

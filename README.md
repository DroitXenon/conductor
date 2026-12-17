# conductor

Turn an idea into a ready-to-work project, then open all your AI agents on it.

```
idea  ->  names from every AI  ->  ~/Developer/project/<name>  ->  GitHub  ->  tmux with all agents
```

## Install

```sh
./install.sh          # symlinks bin/conductor onto your PATH
conductor doctor      # checks tools, offers to brew install gum and glow
```

Requires: `git`, `gh`, `tmux`, `fzf`. Optional: `gum` (menus and spinners), `glow` (Markdown), `lazygit`.
Agents used when installed: `claude` (Claude Pro), `codex` (ChatGPT Plus), `copilot` (GitHub Copilot), `agy` (Antigravity / Gemini).

## Usage

| Command | What it does |
|---|---|
| `conductor` / `conductor new` | Start from a new idea |
| `conductor open [name]` | Reopen a project in the agent layout (fzf picker without a name) |
| `conductor doctor` | Show which tools and agents are available |

### What `conductor new` does

1. **Idea**: you describe it in a multi-line editor.
2. **Names**: asks every installed agent for 8 names at the same time, merges the results, and marks names already used by a folder or one of your GitHub repos. Pick one in fzf, type your own, or regenerate with feedback.
3. **Scaffold**: creates `~/Developer/project/<name>` with git, `README.md`, `.gitignore`, `docs/idea.md` (your idea and every name candidate), and `AGENTS.md`. `CLAUDE.md`, `GEMINI.md`, and `.github/copilot-instructions.md` are symlinks to `AGENTS.md`, so every agent follows the same rules.
4. **GitHub (teach mode)**: explains git, remotes, and `gh`. Then it shows each command with a reason and asks before running it: git identity, `gh auth login`, `gh repo create --source . --push`, and `git remote -v`. You can skip this step.
5. **Agents**: opens a tmux session named after the project:
   - `agents` window: `claude | codex` on top, `copilot | agy` below
   - `git` window: lazygit
   - `shell` window

   Optionally, Claude starts in plan mode with a kickoff prompt.

On first open, each agent asks you to trust the new folder. This happens once per project.

## Settings

| Variable | Default |
|---|---|
| `CONDUCTOR_PROJECTS_DIR` | `~/Developer/project` |
| `CONDUCTOR_NAME_TIMEOUT` | `90` (seconds per agent while brainstorming) |

## Layout

```
bin/conductor     entry point and subcommands
lib/ui.zsh        gum wrappers with plain-prompt fallbacks
lib/deps.zsh      tool and agent detection, optional installs
lib/naming.zsh    parallel name brainstorm and picker
lib/scaffold.zsh  project files and first commit
lib/github.zsh    guided GitHub linking
lib/session.zsh   tmux layout
templates/        AGENTS.md, README, .gitignore, GitHub guide
```

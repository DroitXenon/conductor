# Linking your project to GitHub

**git** tracks the history of your project on your computer.
**GitHub** stores a copy online, so you can back it up, share it, and use Copilot PR reviews.

The link between them is a **remote**: a named URL (usually `origin`) that your local repo
pushes to and pulls from.

Steps conductor will walk you through:

1. **Git identity**: your name and email go on every commit (set once per computer).
2. **`gh auth login`**: logs the GitHub CLI into your account (once per computer). It also
   sets up git so `git push` works without typing a password.
3. **`gh repo create`**: creates the repo on GitHub, adds it as `origin`, and pushes your
   first commit. You can choose private or public.
4. **`git remote -v`**: shows that the link works.

After that, the daily loop is: **commit** (save a snapshot locally), then **push** (upload it).
In lazygit, press `c` to commit and `P` to push.

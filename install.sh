#!/usr/bin/env zsh
# Put `conductor` on your PATH by symlinking bin/conductor.
set -e
src=${0:A:h}/bin/conductor
chmod +x $src
if [[ -w /opt/homebrew/bin ]]; then
  dest=/opt/homebrew/bin
else
  dest=$HOME/.local/bin
  mkdir -p $dest
  [[ :$PATH: == *:$dest:* ]] || print "Add this to ~/.zshrc:  export PATH=\"$dest:\$PATH\""
fi
ln -sf $src $dest/conductor
print "Installed: $dest/conductor -> $src"
print "Next: run 'conductor doctor', then 'conductor'."

#!/bin/sh
# Prints the Cloudflare Preview name for a git branch: lowercase letters, digits
# and dashes, starting with a letter, and short enough that "<name>-gazeling"
# fits in one DNS label. Example: feat/Dark-Mode -> feat-dark-mode
name=$(printf '%s' "$1" | tr '[:upper:]' '[:lower:]' | sed -E 's/[^a-z0-9]+/-/g; s/^-+//' | cut -c1-48 | sed -E 's/-+$//')
case "$name" in
  [a-z]*) ;;
  *) name="b-$name" ;;
esac
printf '%s\n' "$name"

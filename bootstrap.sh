#!/usr/bin/env bash
# Idempotent installer for the always-on "Caveman ultra" VS Code Copilot instructions file.
# Writes exactly one file. Never touches anything else.
set -euo pipefail

MARKER='ultracave-managed'
NAME='caveman.instructions.md'
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
SRC="$HERE/$NAME"

mode=install; dry=0; force=0; where=copilot; insiders=0; dir=''

usage() {
  cat <<EOF
Usage: ./bootstrap.sh [options]
  (default)        install or update ~/.copilot/instructions/$NAME
  --vscode         target the VS Code user prompts folder instead
  --insiders       with --vscode: use "Code - Insiders" instead of "Code"
  --dir PATH       target this folder instead
  --dry-run        show what would happen, change nothing
  --force          replace an existing file this script did not create (backed up first)
  --uninstall      remove the file, only if this script created it
  --status         show state and exit
  --print          print the file contents and exit
EOF
}

while [ $# -gt 0 ]; do
  case "$1" in
    --vscode) where=vscode ;;
    --insiders) insiders=1 ;;
    --dir) shift; dir="${1:?--dir needs a path}" ;;
    --dry-run) dry=1 ;;
    --force) force=1 ;;
    --uninstall) mode=uninstall ;;
    --status) mode=status ;;
    --print) mode=print ;;
    -h|--help) usage; exit 0 ;;
    *) echo "unknown option: $1" >&2; usage >&2; exit 2 ;;
  esac
  shift
done

[ -f "$SRC" ] || { echo "error: $SRC not found. Run from a full clone of the repo." >&2; exit 1; }
[ "$mode" = print ] && { cat "$SRC"; exit 0; }
grep -q "$MARKER" "$SRC" || { echo "error: source file has no $MARKER marker; refusing." >&2; exit 1; }

if [ -z "$dir" ]; then
  if [ "$where" = copilot ]; then
    dir="$HOME/.copilot/instructions"
  else
    app='Code'; [ "$insiders" = 1 ] && app='Code - Insiders'
    case "$(uname -s)" in
      Darwin) dir="$HOME/Library/Application Support/$app/User/prompts" ;;
      *)      dir="${XDG_CONFIG_HOME:-$HOME/.config}/$app/User/prompts" ;;
    esac
  fi
fi
dest="$dir/$NAME"

run() { if [ "$dry" = 1 ]; then echo "[dry-run] $*"; else "$@"; fi; }
ts() { date +%Y%m%d-%H%M%S; }

state() {
  if [ -L "$dest" ]; then echo symlink
  elif [ ! -e "$dest" ]; then echo absent
  elif cmp -s "$SRC" "$dest"; then echo identical
  elif grep -q "$MARKER" "$dest"; then echo ours-outdated
  else echo foreign
  fi
}

s="$(state)"

if [ "$mode" = status ]; then
  echo "target: $dest"; echo "state:  $s"
  case "$s" in
    absent) echo "next:   run ./bootstrap.sh" ;;
    identical) echo "next:   nothing, up to date" ;;
    ours-outdated) echo "next:   run ./bootstrap.sh to update (old copy is backed up)" ;;
    foreign) echo "next:   file exists but was not created by this script; inspect it, then --force" ;;
    symlink) echo "next:   target is a symlink; refusing to touch it" ;;
  esac
  exit 0
fi

if [ "$mode" = uninstall ]; then
  case "$s" in
    absent) echo "nothing to remove: $dest"; exit 0 ;;
    symlink) echo "refusing: $dest is a symlink" >&2; exit 1 ;;
    foreign) echo "refusing: $dest was not created by this script (no $MARKER marker)" >&2; exit 1 ;;
    *) run rm -v -- "$dest"; echo "removed. Restart VS Code."; exit 0 ;;
  esac
fi

case "$s" in
  identical)
    echo "already installed and up to date: $dest"; exit 0 ;;
  symlink)
    echo "refusing: $dest is a symlink. Remove it yourself, then rerun." >&2; exit 1 ;;
  foreign)
    if [ "$force" != 1 ]; then
      echo "refusing: $dest exists and was not created by this script." >&2
      echo "diff (existing vs new):" >&2
      diff -u "$dest" "$SRC" >&2 || true
      echo "If it is from an earlier caveman install and you want to replace it, rerun with --force (a backup is kept)." >&2
      exit 1
    fi ;;
esac

run mkdir -p -- "$dir"
if [ -e "$dest" ]; then
  bak="$dest.bak.$(ts)"; n=1
  while [ -e "$bak" ]; do bak="$dest.bak.$(ts).$n"; n=$((n+1)); done
  run cp -p -- "$dest" "$bak"
  echo "backup: $bak"
fi

if [ "$dry" = 1 ]; then
  echo "[dry-run] would write $dest from $SRC"
else
  tmp="$(mktemp "$dir/.$NAME.XXXXXX")"
  trap 'rm -f -- "$tmp"' EXIT
  cp -- "$SRC" "$tmp"
  chmod 644 "$tmp"
  mv -f -- "$tmp" "$dest"
  trap - EXIT
  cmp -s "$SRC" "$dest" || { echo "error: written file does not match source" >&2; exit 1; }
  echo "installed: $dest"
fi
echo "next: restart VS Code, open a new chat, ask something simple. Reply should be fragments."

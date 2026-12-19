#!/bin/sh

set -e

DIR="$(cd "$(dirname "$0")" && pwd)"

# ~/.claude/CLAUDE.md is a regular file that imports the shared one, not a symlink to it:
# this repository is public, so notes private to one computer go below the import line.
SHARED="$DIR/CLAUDE.md"
LOCAL="$HOME/.claude/CLAUDE.md"
# Claude Code on Windows needs C:/..., not Git Bash's /c/...
if command -v cygpath >/dev/null; then
    IMPORT="@$(cygpath -m "$SHARED")"
else
    IMPORT="@$SHARED"
fi

if [ -L "$LOCAL" ] && [ "$LOCAL" -ef "$SHARED" ]; then
    rm "$LOCAL"
fi
if [ ! -e "$LOCAL" ]; then
    mkdir -p "$(dirname "$LOCAL")"
    echo "$IMPORT" > "$LOCAL"
    echo "  $LOCAL imports $SHARED"
elif ! tr -d '\r' < "$LOCAL" | grep -qxF "$IMPORT"; then
    REST="$(cat "$LOCAL")"
    printf '%s\n\n%s\n' "$IMPORT" "$REST" > "$LOCAL"
    echo "  $LOCAL now imports $SHARED, the rest is kept"
fi

# Define symlinks as "source:target" pairs
SYMLINKS="
skills/discuss:$HOME/.claude/skills/discuss
skills/terms:$HOME/.claude/skills/terms
"

# Categorize each symlink
SKIP=""
OVERWRITE=""
NEW=""

for pair in $SYMLINKS; do
    src="$DIR/$(echo "$pair" | cut -d: -f1)"
    dst="$(echo "$pair" | cut -d: -f2)"

    if [ -L "$dst" ] && [ "$(readlink "$dst")" = "$src" ]; then
        SKIP="$SKIP $dst"
    elif [ -e "$dst" ] || [ -L "$dst" ]; then
        OVERWRITE="$OVERWRITE $dst"
    else
        NEW="$NEW $dst"
    fi
done

# Report what will happen
if [ -n "$SKIP" ]; then
    echo "Already linked (skip):"
    for f in $SKIP; do echo "    $f"; done
    echo ""
fi

if [ -n "$NEW" ]; then
    echo "New (create):"
    for f in $NEW; do echo "    $f"; done
    echo ""
fi

if [ -n "$OVERWRITE" ]; then
    echo "Exists (overwrite):"
    for f in $OVERWRITE; do echo "    $f"; done
    echo ""
    printf "Overwrite these files? (y/N): "
    read ans
    if [ "$ans" != "y" ]; then
        echo "Aborted."
        exit 1
    fi
    echo ""
fi

# Create symlinks
for pair in $SYMLINKS; do
    src="$DIR/$(echo "$pair" | cut -d: -f1)"
    dst="$(echo "$pair" | cut -d: -f2)"

    # Skip already correct
    if [ -L "$dst" ] && [ "$(readlink "$dst")" = "$src" ]; then
        continue
    fi

    mkdir -p "$(dirname "$dst")"
    rm -rf "$dst"
    ln -snf "$src" "$dst"
    echo "  $dst -> $src"
done

echo ""
echo "Done."

#!/usr/bin/env bash
set -euo pipefail

# Agent Skills — Multi-platform installer
# Creates symlinks from each AI agent platform's discovery directory
# to the canonical skills/ source in this repo.
#
# Safe to re-run (idempotent). Auto-detects available platforms.

# --- Resolve repo root (works from any clone location) ---

REPO_DIR="$(cd "$(dirname "$0")" && pwd)"
SKILLS_DIR="$REPO_DIR/skills"

# --- Helpers ---

info()  { printf '[done] %s\n' "$1"; }
skip()  { printf '[skip] %s\n' "$1"; }
warn()  { printf '[WARN] %s\n' "$1"; }

# Sentinel used for idempotency checks in appended config blocks
SENTINEL="# agent-skills:installed"

# Check if stdin is a terminal (for interactive prompts)
is_interactive() { [ -t 0 ]; }

# Prompt user for yes/no. Defaults to "no" in non-interactive mode.
confirm() {
    local prompt="$1"
    if ! is_interactive; then
        return 1  # default no in non-interactive
    fi
    printf '%s [y/N] ' "$prompt"
    read -r answer
    case "$answer" in
        [yY]|[yY][eE][sS]) return 0 ;;
        *) return 1 ;;
    esac
}

# Escape string for use as sed replacement value (handles & and \)
sed_escape() {
    printf '%s' "$1" | sed -e 's/[&\\/]/\\&/g'
}

# Create a symlink, skipping if already correct, warning on conflicts
link_skill() {
    local target="$1" link_path="$2" name="$3"
    if [ -L "$link_path" ]; then
        local existing
        existing="$(readlink "$link_path")"
        if [ "$existing" = "$target" ]; then
            skip "$name already linked"
        else
            warn "$link_path points to $existing (expected $target)"
        fi
    elif [ -e "$link_path" ]; then
        warn "$link_path exists but is not a symlink — skipping"
    else
        ln -s "$target" "$link_path"
        info "Linked $name"
    fi
}

# --- Header ---

echo ""
echo "Agent Skills Setup"
echo "==================="
echo "Repo: $REPO_DIR"
echo ""

installed_platforms=()

# ===========================================================================
# 1. Claude Code — ~/.claude/skills/ + ~/.claude/commands/
# ===========================================================================

CLAUDE_DIR="$HOME/.claude"

if command -v claude >/dev/null 2>&1 || [ -d "$CLAUDE_DIR" ]; then
    echo "--- Claude Code ---"
    mkdir -p "$CLAUDE_DIR/skills" "$CLAUDE_DIR/commands"

    # Symlink each skill
    for skill_dir in "$SKILLS_DIR"/*/; do
        skill_name="$(basename "$skill_dir")"
        link_skill "$skill_dir" "$CLAUDE_DIR/skills/$skill_name" "claude/skills/$skill_name"
    done

    # Install slash commands (copy with path rewriting)
    REPO_CMDS="$REPO_DIR/.claude/commands"
    if [ -d "$REPO_CMDS" ]; then
        for cmd in "$REPO_CMDS"/*.md; do
            [ -f "$cmd" ] || continue
            name="$(basename "$cmd")"
            target="$CLAUDE_DIR/commands/$name"
            if [ -f "$target" ] && grep -q "$SENTINEL" "$target" 2>/dev/null; then
                skip "/$name command already installed"
            elif [ -f "$target" ]; then
                warn "$target exists (not ours) — skipping. Remove it to install the skills version."
            else
                escaped_path="$(sed_escape "$REPO_DIR")"
                sed "s|~/agent-skills|$escaped_path|g" "$cmd" > "$target"
                echo "$SENTINEL" >> "$target"
                info "Installed /$name command"
            fi
        done
    fi

    # Offer to update ~/.claude/CLAUDE.md
    CLAUDE_MD="$CLAUDE_DIR/CLAUDE.md"
    if [ -f "$CLAUDE_MD" ] && grep -q "$SENTINEL" "$CLAUDE_MD" 2>/dev/null; then
        skip "~/.claude/CLAUDE.md already configured"
    elif confirm "Add skills reference to ~/.claude/CLAUDE.md?"; then
        {
            echo ""
            echo "$SENTINEL"
            echo "## Skills Library"
            echo "I have a skills library at $REPO_DIR. When a task matches one of these"
            echo "skills, read the SKILL.md before starting work."
            echo ""
            echo "Available skills:"
            for skill_dir in "$SKILLS_DIR"/*/; do
                skill_name="$(basename "$skill_dir")"
                echo "- \`$REPO_DIR/skills/$skill_name/SKILL.md\`"
            done
        } >> "$CLAUDE_MD"
        info "Updated ~/.claude/CLAUDE.md"
    else
        skip "~/.claude/CLAUDE.md (declined or non-interactive)"
    fi

    installed_platforms+=("Claude Code")
    echo ""
fi

# ===========================================================================
# 2. Codex CLI — ~/.codex/skills/
# ===========================================================================

CODEX_DIR="$HOME/.codex"

if command -v codex >/dev/null 2>&1 || [ -d "$CODEX_DIR" ]; then
    echo "--- Codex CLI ---"
    mkdir -p "$CODEX_DIR/skills"

    for skill_dir in "$SKILLS_DIR"/*/; do
        skill_name="$(basename "$skill_dir")"
        link_skill "$skill_dir" "$CODEX_DIR/skills/$skill_name" "codex/skills/$skill_name"
    done

    # Offer to update AGENTS.md in the repo
    AGENTS_MD="$REPO_DIR/AGENTS.md"
    if [ -f "$AGENTS_MD" ] && grep -q "$SENTINEL" "$AGENTS_MD" 2>/dev/null; then
        skip "AGENTS.md already configured"
    elif confirm "Create AGENTS.md in the repo for Codex CLI?"; then
        {
            echo "$SENTINEL"
            echo "## Skills Library"
            echo "Skills are available in the skills/ directory. When a task matches one of these"
            echo "skills, read the SKILL.md before starting work."
            echo ""
            echo "Available skills:"
            for skill_dir in "$SKILLS_DIR"/*/; do
                skill_name="$(basename "$skill_dir")"
                echo "- \`skills/$skill_name/SKILL.md\`"
            done
        } > "$AGENTS_MD"
        info "Created AGENTS.md"
    else
        skip "AGENTS.md (declined or non-interactive)"
    fi

    installed_platforms+=("Codex CLI")
    echo ""
fi

# ===========================================================================
# 3. Gemini CLI — ~/.gemini/skills/
# ===========================================================================

GEMINI_DIR="$HOME/.gemini"

if command -v gemini >/dev/null 2>&1 || [ -d "$GEMINI_DIR" ]; then
    echo "--- Gemini CLI ---"
    mkdir -p "$GEMINI_DIR/skills"

    for skill_dir in "$SKILLS_DIR"/*/; do
        skill_name="$(basename "$skill_dir")"
        link_skill "$skill_dir" "$GEMINI_DIR/skills/$skill_name" "gemini/skills/$skill_name"
    done

    installed_platforms+=("Gemini CLI")
    echo ""
fi

# ===========================================================================
# 4. VS Code / Copilot — ~/.github/skills/
# ===========================================================================

GITHUB_DIR="$HOME/.github"

if [ -d "$GITHUB_DIR" ] || command -v code >/dev/null 2>&1; then
    echo "--- VS Code / Copilot ---"
    mkdir -p "$GITHUB_DIR/skills"

    for skill_dir in "$SKILLS_DIR"/*/; do
        skill_name="$(basename "$skill_dir")"
        link_skill "$skill_dir" "$GITHUB_DIR/skills/$skill_name" "github/skills/$skill_name"
    done

    installed_platforms+=("VS Code / Copilot")
    echo ""
fi

# ===========================================================================
# Summary
# ===========================================================================

echo "==================="
if [ ${#installed_platforms[@]} -eq 0 ]; then
    echo "No supported platforms detected."
    echo "Manually symlink skills/ into your platform's discovery directory."
else
    echo "Installed for: ${installed_platforms[*]}"
fi
echo ""
echo "Usage:"
echo "  Claude Code:  claude  →  /document src/some_file.cpp"
echo "  Codex CLI:    codex   →  \"document src/some_file.cpp\""
echo "  Other:        Reference the skill in your prompt"
echo ""
echo "To add a new skill, create skills/<name>/SKILL.md and re-run this script."

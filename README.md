# Agent Skills

A cross-platform library of reusable AI agent skills, built on the
[Agent Skills open standard](https://agentskills.io/specification).

Skills are portable prompt packages that work across 26+ AI agent platforms
including Claude Code, Codex CLI, GitHub Copilot, Cursor, Gemini CLI, and more.

## Quick Start

```bash
git clone git@github.com:MikesRND/agent-skills.git ~/agent-skills
cd ~/agent-skills
./setup.sh
```

The setup script auto-detects which platforms you have installed and creates
the appropriate symlinks. Safe to re-run at any time.

## Available Skills

| Skill | Description | Platforms Tested |
|-------|-------------|------------------|
| [code-documenter](skills/code-documenter/) | Analyze a source file or code object and produce standardized documentation with Mermaid diagrams | Claude Code, Codex CLI |

## Usage

**Claude Code** — via slash command:
```
/document src/stream_processor.h
```

**Codex CLI** — describe the task (skill auto-invokes):
```
document src/stream_processor.h
```

**Copilot / Cursor / Gemini** — reference the skill in your prompt:
```
Using the code-documenter skill, analyze src/stream_processor.h
```

## Skill Structure

Every skill follows the [Agent Skills standard](https://agentskills.io/specification):

```
skills/<name>/
├── SKILL.md       # Entrypoint — YAML frontmatter + instructions (< 500 lines)
├── assets/        # Templates, schemas, static resources
├── examples/      # Worked output examples (few-shot learning)
└── references/    # Additional docs loaded on demand
```

Only `name` + `description` from the frontmatter (~100 tokens) are loaded at
startup. The full SKILL.md loads when the skill is activated. Supporting files
load only when referenced — keeping context usage minimal.

## Repository Layout

```
agent-skills/
├── README.md                   # This file
├── LICENSE                     # MIT
├── CONVENTIONS.md              # Shared diagram/doc standards (cross-skill)
├── setup.sh                    # Multi-platform installer
├── .gitignore
├── skills/                     # Canonical skill source (platform-neutral)
│   └── code-documenter/
│       ├── SKILL.md
│       ├── assets/             # Documentation templates
│       ├── examples/           # Worked output examples
│       └── references/         # Symlink to shared CONVENTIONS.md
└── .claude/
    └── commands/
        └── document.md         # Claude Code slash command
```

The `skills/` directory is the single source of truth. Each platform's
discovery path (`~/.claude/skills/`, `~/.codex/skills/`, etc.) gets symlinks
pointing here — no duplication.

## Adding a New Skill

1. Create `skills/<name>/SKILL.md` with YAML frontmatter:
   ```yaml
   ---
   name: my-skill
   description: >
     What it does and when to use it.
   ---
   ```
2. Add `assets/`, `examples/`, `references/` as needed
3. Optionally add `.claude/commands/<verb>.md` for a slash command
4. Run `./setup.sh` to register with all platforms
5. Validate: `skills-ref validate skills/<name>` (if [agentskills CLI](https://github.com/agentskills/agentskills) is installed)

## Design Principles

- **One skill, one job.** Each skill handles a specific task type. Compose
  them rather than building monoliths.
- **Examples are the spec.** Templates define structure; examples define
  quality. Always include worked examples showing the exact output standard.
- **Diagrams match the code.** Don't include diagrams for the sake of it.
  Each skill specifies a selection matrix: what the code IS determines
  which diagrams apply.
- **Consistent vocabulary.** All skills share the same Mermaid node shape
  conventions defined in [CONVENTIONS.md](CONVENTIONS.md).
- **Platform-neutral source.** Skills live in `skills/`, not inside any
  platform's config directory. Symlinks bridge the gap.

## Links

- [Agent Skills specification](https://agentskills.io/specification)
- [skills.sh](https://skills.sh) — skill distribution
- [skillsmp.com](https://skillsmp.com) — skill marketplace
- [agentskills CLI](https://github.com/agentskills/agentskills) — validation tool

## License

[MIT](LICENSE)

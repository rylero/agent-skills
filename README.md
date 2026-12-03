# agent-skills

Personal [Agent Skills](https://agentskills.io) used in both **Cursor** and **Claude Code**.

Canonical files live in this repo. On a machine they are linked into:

| Product | Link |
| --- | --- |
| Cursor (both surfaces) | `~/.agents/skills` → `skills/` |
| Claude Code | `~/.claude/skills/<name>` → `skills/<name>` |

Cursor IDE subagents for `/council` stay in `~/.cursor/agents` and are not in this repo.

## Install

```powershell
# Windows
git clone https://github.com/rylero/agent-skills.git
cd agent-skills
.\install.ps1
```

```bash
# macOS / Linux
git clone https://github.com/rylero/agent-skills.git
cd agent-skills
chmod +x install.sh && ./install.sh
```

Re-run the installer after pulling new skills so Claude Code gets a junction per skill. Cursor picks up new folders automatically through `~/.agents/skills`.

## Skills

| Skill | Use |
| --- | --- |
| `council` | Multi-model council (T3 or Cursor IDE) |
| `chiefdelphi` | Research FRC design questions on Chief Delphi |
| `distill-rule` | Turn a robot failure or telemetry field into a Penguin Quality rule |
| `frc-code-quality` | FRC robot-code doctrine (tests, IO, coordinators) |
| `grill-me` | Interview a plan until the decision tree is resolved |
| `grill-with-docs` | Same grilling, grounded in the project's docs |
| `handoff` | Compact a conversation for the next agent |
| `replay` | Deterministic AdvantageKit log replay |
| `scope` | Analyze `.wpilog` files / live NT with ClaudeScope |
| `simulate` | Headless FRC sim + ClaudeScope |

## Layout

```
skills/
  <skill-name>/SKILL.md
install.ps1
install.sh
```

# Agentic Commands

A starter framework for daily-development **agentic commands** packaged as [Agent Skills](https://agentskills.io). Each command is a skill directory with a `SKILL.md` file. Copy the template, fill in your workflow, and install with the [Skills CLI](https://skills.sh).

## Create a command

```bash
cp -r skills/_template skills/my-command
```

Edit `skills/my-command/SKILL.md`:

- Set `name` to match the folder (e.g. `my-command`)
- Write a `description` with **what** the command does and **when** to use it
- Replace placeholder sections in the body
- Remove `metadata.internal` from frontmatter

## Install

After at least one **public** skill exists (not `_template`):

```bash
npx skills add <owner>/agentic-commands
npx skills add <owner>/agentic-commands@my-command -a cursor -y
```

With only `skills/_template` present, `npx skills add <repo>` reports no public skills. That is expected until you add commands.

## Local verify

Validate the template parses:

```bash
INSTALL_INTERNAL_SKILLS=1 npx skills add . --list
```

After adding a public command:

```bash
npx skills add . --list
```

## Usage in Cursor

Commands use `disable-model-invocation: true` so they run when you **explicitly** select the skill (Skills picker or `@skill`), not from ambient auto-trigger.

See [CONTRIBUTING.md](CONTRIBUTING.md) for authoring guidelines.

## Links

- [Agent Skills specification](https://agentskills.io)
- [Skills directory](https://skills.sh)

## License

MIT — see [LICENSE](LICENSE).

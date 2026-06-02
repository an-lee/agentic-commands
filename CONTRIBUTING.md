# Contributing

## Add a new command

1. Copy the template:

   ```bash
   cp -r skills/_template skills/<new-name>
   ```

2. Edit `skills/<new-name>/SKILL.md`:

   - Set `name` in frontmatter to match the directory (lowercase, hyphens only)
   - Write `description` (1–1024 chars): what the command does and when to invoke it
   - Replace all `PLACEHOLDER` text in the body
   - Remove `metadata.internal` from frontmatter
   - Keep `disable-model-invocation: true` for explicit slash-style commands; omit it only if the agent should auto-apply from context

3. Verify discovery:

   ```bash
   npx skills add . --list
   ```

## Checklist

- [ ] `name` matches the parent directory
- [ ] `description` includes trigger terms (WHAT + WHEN)
- [ ] No secrets or credentials in the repo
- [ ] `metadata.internal` removed for public commands

## Optional directories

Per skill, add only when needed:

- `scripts/` — helper scripts the agent may run
- `references/` — extra docs loaded on demand
- `assets/` — templates and static resources

Keep `SKILL.md` focused; move long reference material into `references/`.

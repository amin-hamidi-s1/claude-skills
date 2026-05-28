# Contributing

Thanks for considering a contribution. This repo contains SentinelOne Claude Skills, the `sentinelone-mcp` MCP server, and supporting tooling.

## Quick start

1. Fork the repo and clone your fork.
2. Create a branch off `main`: `git checkout -b feat/<short-name>` or `fix/<short-name>`.
3. Make your changes.
4. Run the test suite for any code you touched:
   - `sentinelone-mcp/`: `cd sentinelone-mcp && npm test`
5. If you change tool definitions or counts in `sentinelone-mcp/`, regenerate the README table: `npm run regen:readme`.
6. Commit with a clear message describing the **why**, not just the **what**.
7. Push the branch and open a PR against `main`.

## What counts as a good PR

- Scoped: one logical change per PR.
- Tested: new code has matching tests; existing tests still pass.
- Documented: any user-facing change updates the README, deploy docs, or CHANGELOG.
- No drift: the `npm run regen:readme -- --check` script must pass for `sentinelone-mcp/` changes.

## Skills vs MCP vs plugin

Three components live in this repo:

- **Skills** under `sentinelone-*/` directories. Each has a `SKILL.md` and supporting scripts. Skills are loaded by Claude when their trigger phrases match a user message.
- **MCP server** at `sentinelone-mcp/`. The Node.js process that wraps S1 + SDL + HA APIs and exposes them as MCP tools. See `sentinelone-mcp/README.md` for the architecture.
- **Plugin** at `sentinelone-skills-plugin/`. Distributable `.plugin` bundle that ships all skills together. Rebuild with `cd sentinelone-skills-plugin && bash scripts/build.sh`.

Most contributions touch only one of the three. Cross-component changes should explain the coupling in the PR description.

## Local dev for the MCP server

```bash
cd sentinelone-mcp
node --version            # 18.0.0 or newer
npm install               # zero deps but creates package-lock for reproducibility
npm test                  # smoke + stdio + HTTP suites
npm run start             # stdio mode
npm run start:http        # HTTP on 127.0.0.1:8765
```

## Local dev for a skill

Drop the skill folder into `~/.claude/skills/` and start Claude. Skills are loaded based on their trigger phrases in `SKILL.md` frontmatter.

To test changes against the bundled plugin, rebuild: `cd sentinelone-skills-plugin && bash scripts/build.sh --clean`.

## Reporting bugs and requesting features

Use the issue templates at `.github/ISSUE_TEMPLATE/`. Security issues should NOT go in issues; see `SECURITY.md`.

## Code of Conduct

Everyone interacting in this project is expected to follow the [Code of Conduct](./CODE_OF_CONDUCT.md).

## License

By contributing, you agree your contributions are licensed under the [MIT License](./LICENSE).

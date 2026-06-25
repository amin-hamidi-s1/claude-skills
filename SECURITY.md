# Security Policy

## Reporting a vulnerability

If you believe you have found a security vulnerability in this repository — particularly in `sentinelone-mcp/` or any of the skills' API client code — **do not open a public issue**. Email the maintainer directly:

**prithvi.moses@sentinelone.com**

Include enough detail to reproduce the issue: affected version, steps to trigger, observed behaviour, expected behaviour, and any proof-of-concept.

You should receive an initial response within 3 business days acknowledging receipt. Fixes for confirmed issues are typically released within 30 days of confirmation, depending on severity.

## What's in scope

- `sentinelone-mcp/` — the MCP server, including transport, auth, credential handling, and tool dispatch.
- `sentinelone-*/scripts/` — Python client code that talks to SentinelOne APIs.
- `sentinelone-skills-plugin/` — packaging logic.
- `deploy/` artifacts — systemd unit, Caddyfile template, install script.

## What's out of scope

- Vulnerabilities in upstream Node.js, npm, or any of the SentinelOne APIs (report those to the respective vendors).
- Issues that require a malicious actor to already have host-level access (root, or the `mcp` system user).
- Findings that depend on disabling the bearer token allowlist when the server is exposed beyond `127.0.0.1`. The README's `auth` section is explicit that this is not a supported deployment.

## Coordinated disclosure

We prefer coordinated disclosure: report privately first, give us a reasonable window to ship a fix, then we publish a release note and credit the reporter (unless they prefer to remain anonymous).

## Hardening checklist for operators

If you run `sentinelone-mcp` as a shared service, the deployment guide (`sentinelone-mcp/deploy/README.md`) covers:

- Service user (`mcp`) with no shell.
- Credential and bearer-token files at mode 0600.
- Bind to `127.0.0.1` with TLS-terminating reverse proxy in front.
- Per-user bearer tokens (not one shared token) so revocation is per-user.
- Audit log via journald.

If you are deviating from any of these, document the trade-off internally.

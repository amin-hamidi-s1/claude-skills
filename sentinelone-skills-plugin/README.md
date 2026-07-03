# SentinelOne Skills Plugin

Claude skills for SentinelOne SecOps workflows. Eight skills are included:

| Skill | What it does |
|-------|-------------|
| sentinelone-powerquery | Write, debug, and run PowerQuery threat hunts and STAR detection rules |
| sentinelone-mgmt-console-api | Query and act on the Management Console (threats, alerts, agents, IOCs, RemoteOps, UAM, Purple AI) |
| sentinelone-sdl-api | Read and write data via the Singularity Data Lake API (ingest, queries, parsers, dashboards) |
| sentinelone-sdl-dashboard | Design, author, and deploy SDL dashboards: panels, tabs, parameters, and full dashboard JSON |
| sentinelone-sdl-log-parser | Author and validate SDL log parsers for any log format |
| sentinelone-hyperautomation | Design and generate Hyperautomation workflow JSON, with optional live console import |
| sentinelone-sdl-solutions | Deploy packaged, repeatable SDL solutions from one short prompt: data source onboarding (raw stream to OCSF, enrichment, dashboard, MITRE detections, threat-response flow), asset enrichment of raw logs, and UEBA behavioural anomaly detection (z-score baselining of any signal). Orchestrates the other six skills |
| soc-investigator | Autonomous, staged DFIR investigation of SentinelOne alerts (SHORT / MEDIUM / LONG modes) with tool discovery, intake, IOC enrichment, per-endpoint PowerQuery forensics, optional third-party correlation and anomaly detection, and the SOC Analyst evidence-discipline and verdict gates |

---

## Setup

These skills need SentinelOne credentials. Every key, where to get each one, the two token types, and the resolution order are documented canonically in **[docs/credentials.md](../docs/credentials.md)**.

- **With `sentinelone-mcp` (recommended):** set the keys as env vars on the MCP server in `claude_desktop_config.json`. Use the ready-to-paste config block from your install path in the [README Installation section](../README.md#installation) (Docker, npx/uvx, or team VM).
- **Without `sentinelone-mcp` (direct skill use):** drop a `credentials.json` into your Cowork project folder; the plugin's SessionStart hook auto-discovers it. See [docs/credentials.md](../docs/credentials.md#setting-up-credentialsjson-cowork).

Minimum keys: `S1_CONSOLE_URL` + `S1_CONSOLE_API_TOKEN` cover most skills (including SDL query and config-read on Management Z SP5+). Add `SDL_XDR_URL` plus the `SDL_*` keys for the SDL skills (`sentinelone-sdl-api`, `sentinelone-sdl-dashboard`, `sentinelone-sdl-log-parser`), and `S1_HEC_INGEST_URL` for log and alert/indicator ingest.

---

## Skills

**sentinelone-powerquery**: Write and run PowerQuery (PQ) queries for Deep Visibility, Event Search, threat hunting, STAR detection rules, and SDL dashboard panels.

**sentinelone-mgmt-console-api**: Interact with the SentinelOne Management Console REST and GraphQL APIs (UAM, Purple AI). Covers threats, alerts, agents, sites, groups, exclusions, RemoteOps, Hyperautomation, and IOCs.

**sentinelone-sdl-api**: Read and write data through the Singularity Data Lake API. Supports event ingestion, PowerQuery execution, and configuration file management (parsers, dashboards, lookups).

**sentinelone-sdl-dashboard**: Design, author, and deploy Singularity Data Lake dashboards. Covers all panel types (line, bar, pie, table, number, honeycomb, markdown), multi-tab layouts, parameters, and full dashboard JSON authoring with community examples.

**sentinelone-sdl-log-parser**: Author, edit, debug, and validate SDL log parsers. Handles CEF, syslog, JSON, key=value, multi-line, CSV, and custom formats. Validates end-to-end against a live SDL tenant.

**sentinelone-hyperautomation**: Design and generate SentinelOne Hyperautomation workflow JSON. Covers all trigger types, action types, functions, conditions, loops, and variable handling. Optionally imports workflows to a live console via API. Created by marco.rottigni@sentinelone.com.

**sentinelone-sdl-solutions**: Deploy packaged, repeatable SDL solutions into a customer environment from one short prompt. Three solutions: data source onboarding (locate a raw source by its `parser` attribute, normalise to OCSF, enrich with device/user context, then build a dashboard, MITRE-mapped detections, and a SOC threat-response Hyperautomation playbook) , asset enrichment of raw logs (device/user context from the Asset Inventory), and UEBA behavioural anomaly detection (baseline any signal and flag z-score SPIKE/DROP/SILENT/NEW deviations). Orchestrates the other six skills end to end.

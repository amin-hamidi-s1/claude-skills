# Solution: Asset enrichment of raw logs

Enrich ingested events with device and user context from the Singularity Asset Inventory, so a
thin source log such as `hostname=ABRAX username=adm.webb action=logon` becomes a contextualised
event carrying OS, IP, agent UUID, site, AD principal, SID, group membership, privilege, asset
criticality and risk factors. An analyst can then triage without leaving the event.

This is part of the `sentinelone-sdl-solutions` skill. It orchestrates the primitive skills
(`sentinelone-powerquery`, `sentinelone-sdl-api`, `sentinelone-sdl-log-parser`,
`sentinelone-hyperautomation`); it does not reimplement them.

## Run it with one prompt

The skill runs a short parameter interview, previews the rendered config, then deploys and
validates. Example prompts:

- *"Deploy the asset enrichment solution for Acme on the Acme site"*
- *"Enrich the firewall logs with device and user info"*
- *"Add asset enrichment, query-time only, no parser"*

Adding an enrichment is a single multi-select question, "What should each event be enriched
with?", from this catalog. Pick any combination:

- *"Add enrichment: device context and open vulnerabilities, keyed on hostname"*
- *"Enrich each event with user AD groups and privilege, and the device criticality"*

| Enrichment | Source | Joins by | Example fields |
|---|---|---|---|
| Device context | `datasource assets from 'surface/endpoint'` | hostname | OS, IP, agent UUID, site, criticality, risk factors |
| User / AD context | `datasource assets from 'surface/identity'` | username | principal, SID, domain, DN, groups, privileged, criticality |
| Vulnerabilities | `datasource vulnerabilities` | hostname | open count, critical, high, max CVSS |
| Misconfigurations | `datasource misconfigurations` | hostname | count, high count |
| Open alerts | `datasource alerts` | hostname or user | open count, max severity |
| Cloud resource | `datasource assets from 'surface/cloud'` | hostname / instanceId | provider, account, region, instance type |

Everything else (artifact name prefix, the source being enriched, key field names, the per-source
field set, empty-value suppression, target site) is auto-derived and shown in the preview, not
prompted.

## Enrichment modes

| Mode | When applied | Stored on event | Table cap | Best for |
|---|---|---|---|---|
| Parser (default) | at ingest | yes, all fields | up to 150 MB per table | always-on context on a source |
| Query-time `\| lookup` | at query time | no | up to 150 MB per table | lean storage, analyst picks fields, dashboards |
| Automatic lookup | at query time, tenant-wide | no | 100 rows / 5 MB / 50 cols | small shared reference sets only |

## What gets deployed

- One SDL datatable per selected enrichment, built from the `assets` datasource with `savelookup`
  (empty `riskFactors` `"[]"` is converted to null so no empty field is written).
- Parser mode: an SDL log parser with `computeFields | lookup` rewrites that join by hostname and
  username. Query mode: ready-to-run `| lookup` snippets instead.
- Optional Hyperautomation flow that re-runs the savelookup queries daily to keep tables current.

## Validation

The deployment ingests a sample whose hostname and username exist in the tables, then queries the
event back to confirm the `device_*` and `user_*` fields populate and that empty values are null,
not `"[]"`. `metadata.version` is the parser propagation canary.

## Notes and limits

- Lookup datatables can be up to 150 MB each, so the savelookup `limit` can be raised for large
  inventories. The 100-row / 5 MB cap applies only to automatic lookups.
- `samAccountName` is not unique across AD domains; use `principalName` (DOMAIN\\sam) when the logs
  carry that form.
- The Hyperautomation refresh actions must bind the **SentinelOne SDL** connection (Bearer). The
  SentinelOne mgmt connection (ApiToken) returns HTTP 500 against the SDL query endpoint.

## For engineers

The execution detail (savelookup builders, parser template, deploy order, gotchas) lives in the
playbook the skill reads: [`sentinelone-sdl-solutions/references/asset-enrichment.md`](../../sentinelone-sdl-solutions/references/asset-enrichment.md).
The `datasource` command reference is
[`sentinelone-powerquery/references/datasource-command.md`](../../sentinelone-powerquery/references/datasource-command.md).

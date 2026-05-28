/**
 * Smoke test: introspect ALL_TOOLS without spawning the server.
 *
 * This is the canonical source-of-truth check for the tool count.
 * If the README, header comment, or any doc says a different number,
 * one of them is wrong, not this test.
 */

import { test } from 'node:test';
import assert from 'node:assert/strict';
import { ALL_TOOLS, TOOL_DEFS, SERVER_INFO } from '../lib/server-core.js';

const EXPECTED_TOOLS = [
  // PowerQuery (3)
  'powerquery_enumerate_sources',
  'powerquery_run',
  'powerquery_schema_discover',
  // Mgmt Console (10)
  's1_api_get',
  's1_api_post',
  's1_api_put',
  's1_api_delete',
  's1_api_patch',
  'purple_ai_alert_summary',
  'uam_list_alerts',
  'uam_get_alert',
  'uam_add_note',
  'uam_set_status',
  // SDL API (5)
  'sdl_list_files',
  'sdl_get_file',
  'sdl_put_file',
  'sdl_delete_file',
  'sdl_upload_logs',
  // Hyperautomation (5)
  'ha_list_workflows',
  'ha_get_workflow',
  'ha_archive_workflow',
  'ha_import_workflow',
  'ha_export_workflow',
  // UAM Ingest (3)
  'uam_ingest_alert',
  'uam_post_indicators',
  'uam_post_alert',
];

test('server version is current', () => {
  assert.equal(SERVER_INFO.version, '1.1.0');
});

test('ALL_TOOLS exposes exactly 26 tools', () => {
  assert.equal(ALL_TOOLS.length, 26, `expected 26, got ${ALL_TOOLS.length}`);
});

test('every expected tool is registered, no extras', () => {
  const actualNames = ALL_TOOLS.map(t => t.name).sort();
  const expectedNames = [...EXPECTED_TOOLS].sort();
  assert.deepEqual(actualNames, expectedNames);
});

test('every tool has name, description, inputSchema, handler', () => {
  for (const t of ALL_TOOLS) {
    assert.ok(typeof t.name === 'string' && t.name.length > 0, `tool missing name: ${JSON.stringify(t)}`);
    assert.ok(typeof t.description === 'string' && t.description.length > 0, `tool ${t.name} missing description`);
    assert.ok(t.inputSchema && typeof t.inputSchema === 'object', `tool ${t.name} missing inputSchema`);
    assert.equal(t.inputSchema.type, 'object', `tool ${t.name} inputSchema.type must be 'object'`);
    assert.ok(typeof t.handler === 'function', `tool ${t.name} missing handler`);
  }
});

test('TOOL_DEFS matches ALL_TOOLS shape and excludes handlers', () => {
  assert.equal(TOOL_DEFS.length, ALL_TOOLS.length);
  for (const def of TOOL_DEFS) {
    assert.ok(def.name);
    assert.ok(def.description);
    assert.ok(def.inputSchema);
    assert.equal(def.handler, undefined, `TOOL_DEFS leaked handler for ${def.name}`);
  }
});

test('no removed tools sneak back in', () => {
  // These were removed 2026-05-03 because the underlying API requires a
  // browser-session teamToken that service-account API tokens never obtain.
  const removed = ['purple_ai_query', 'purple_ai_investigate'];
  const names = new Set(ALL_TOOLS.map(t => t.name));
  for (const r of removed) {
    assert.ok(!names.has(r), `removed tool reintroduced: ${r}`);
  }
});

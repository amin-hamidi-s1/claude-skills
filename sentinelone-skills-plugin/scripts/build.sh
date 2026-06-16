#!/usr/bin/env bash
# build.sh -- build individual .skill files and the combined .plugin for sentinelone-skills
#
# Usage (run from anywhere inside the repo):
#   ./scripts/build.sh            # build everything into dist/
#   ./scripts/build.sh --clean    # remove old .skill/.plugin from dist/ first, then build
#
# Source layout expected (all 7 skills live at the repo root, single source of truth):
#   claude-skills/
#     sentinelone-mgmt-console-api/    <- source skill
#     sentinelone-powerquery/          <- source skill
#     sentinelone-sdl-api/             <- source skill
#     sentinelone-sdl-dashboard/       <- source skill
#     sentinelone-sdl-log-parser/      <- source skill
#     sentinelone-sdl-solutions/       <- source skill
#     sentinelone-hyperautomation/     <- source skill
#     .claude-plugin/marketplace.json  <- marketplace catalog (points at the plugin dir)
#     sentinelone-skills-plugin/
#       .claude-plugin/plugin.json
#       skills/                        <- symlinks to ../../<skill> (committed; keeps the
#                                         plugin dir self-contained for marketplace installs
#                                         without duplicating skill content)
#       scripts/build.sh  (this file)
#       dist/                          <- output
#
# Output in dist/:
#   sentinelone-hyperautomation.skill
#   sentinelone-mgmt-console-api.skill
#   sentinelone-powerquery.skill
#   sentinelone-sdl-api.skill
#   sentinelone-sdl-dashboard.skill
#   sentinelone-sdl-log-parser.skill
#   sentinelone-sdl-solutions.skill
#   sentinelone-skills-v{version}.plugin

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PLUGIN_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"
REPO_ROOT="$(cd "$PLUGIN_DIR/.." && pwd)"
DIST_DIR="$PLUGIN_DIR/dist"

# All skills live at the repo root (single source of truth). The plugin's
# skills/ directory mirrors these as symlinks so the plugin is self-contained
# for direct marketplace installs without duplicating content in git.
SOURCE_SKILLS=(
    sentinelone-mgmt-console-api
    sentinelone-powerquery
    sentinelone-sdl-api
    sentinelone-sdl-dashboard
    sentinelone-sdl-log-parser
    sentinelone-sdl-solutions
    sentinelone-hyperautomation
)

# Read version from plugin.json
PLUGIN_JSON="$PLUGIN_DIR/.claude-plugin/plugin.json"
if [ ! -f "$PLUGIN_JSON" ]; then
    echo "ERROR: $PLUGIN_JSON not found" >&2
    exit 1
fi

VERSION="$(python3 -c "import json; print(json.load(open('$PLUGIN_JSON'))['version'])")"
if [ -z "$VERSION" ]; then
    echo "ERROR: could not read version from $PLUGIN_JSON" >&2
    exit 1
fi

echo "Building sentinelone-skills v$VERSION"
echo "  Repo root : $REPO_ROOT"
echo "  Plugin dir: $PLUGIN_DIR"

# ---------------------------------------------------------------------------
# 0. Sync shared reference files
#    lrq-api.md lives in sentinelone-powerquery and is referenced by two
#    other skills. Copy it so each skill stays self-contained.
# ---------------------------------------------------------------------------
LRQ_SRC="$REPO_ROOT/sentinelone-powerquery/references/lrq-api.md"
for skill_name in sentinelone-mgmt-console-api sentinelone-sdl-api; do
    dest="$REPO_ROOT/$skill_name/references/lrq-api.md"
    if [ -f "$LRQ_SRC" ]; then
        cp "$LRQ_SRC" "$dest"
    else
        echo "  WARNING: $LRQ_SRC not found, skipping sync for $skill_name" >&2
    fi
done

# ---------------------------------------------------------------------------
# 0b. Refresh the committed plugin skills/ symlinks.
#     A marketplace installs the plugin DIRECTORY as-is (Claude Code copies
#     only the plugin dir to its cache, so it cannot reach skills outside the
#     plugin). To keep a single source of truth at the repo root with no
#     duplicated content, plugin skills/ holds symlinks to ../../<skill>.
#     Recreate them here so the set always matches SOURCE_SKILLS.
# ---------------------------------------------------------------------------
PLUGIN_SKILLS_DIR="$PLUGIN_DIR/skills"
mkdir -p "$PLUGIN_SKILLS_DIR"
for skill_name in "${SOURCE_SKILLS[@]}"; do
    link="$PLUGIN_SKILLS_DIR/$skill_name"
    target="../../$skill_name"
    # Idempotent: leave a correct symlink in place (some mounts disallow
    # unlinking). Only (re)create when missing or pointing elsewhere.
    if [ -L "$link" ] && [ "$(readlink "$link")" = "$target" ]; then
        continue
    fi
    rm -rf "$link" 2>/dev/null || true
    ln -s "$target" "$link"
done

# Build into a temp directory first to avoid filesystem permission issues
TMP_DIST="$(mktemp -d)"
trap 'rm -rf "$TMP_DIST"' EXIT

# ---------------------------------------------------------------------------
# 1. Build individual .skill files
# ---------------------------------------------------------------------------
echo ""
echo "Building individual .skill files..."

zip_skill() {
    local skill_name="$1"
    local skill_path="$2"
    local out_file="$TMP_DIST/${skill_name}.skill"

    if [ ! -d "$skill_path" ]; then
        echo "  ERROR: $skill_path not found" >&2
        exit 1
    fi

    echo "  $skill_name.skill  (from $skill_path)"
    local tmp_skill
    tmp_skill="$(mktemp -d)"
    cp -rL "$skill_path" "$tmp_skill/$skill_name"
    # Strip non-distributable artifacts: runtime state, byte-compiled caches,
    # editor cruft. ``baselines/`` holds tenant-specific output from the
    # source-agnostic baseliner (`baseline_anomaly.py`) and MUST NOT ship.
    find "$tmp_skill/$skill_name" \
        \( -type d -name baselines -o \
           -type d -name __pycache__ -o \
           -type d -name reports -o \
           -type d -name charts \) -prune -exec rm -rf {} + 2>/dev/null || true
    find "$tmp_skill/$skill_name" \
        \( -name '*.pyc' -o -name '.DS_Store' -o -name '*.tmp' -o -name '*.log' -o -name '*.bak' -o -name '*.purgebak' -o -name '*.purgebak-pruned*' -o -name '*.orig' \) \
        -delete 2>/dev/null || true
    (cd "$tmp_skill" && zip -qr "$out_file" "$skill_name/")
    rm -rf "$tmp_skill"
}

# All skills sourced from repo root
for skill_name in "${SOURCE_SKILLS[@]}"; do
    zip_skill "$skill_name" "$REPO_ROOT/$skill_name"
done

# ---------------------------------------------------------------------------
# 2. Build the combined .plugin file
# ---------------------------------------------------------------------------
echo ""
PLUGIN_FILENAME="sentinelone-skills-v${VERSION}.plugin"
PLUGIN_FILE="$TMP_DIST/$PLUGIN_FILENAME"
echo "Building plugin: $PLUGIN_FILENAME"

# Stage a clean plugin tree into a temp dir so we can include source skills
# without polluting the actual plugin directory.
TMP_PLUGIN="$(mktemp -d)"
trap 'rm -rf "$TMP_DIST" "$TMP_PLUGIN"' EXIT

# Copy the plugin metadata and hooks (e.g., SessionStart credential bootstrap).
cp -r "$PLUGIN_DIR/.claude-plugin" "$TMP_PLUGIN/"
[ -d "$PLUGIN_DIR/hooks" ] && cp -r "$PLUGIN_DIR/hooks" "$TMP_PLUGIN/"
mkdir -p "$TMP_PLUGIN/skills"

# Copy all source skills in (dereference symlinks with -L so the .plugin is a
# fully self-contained archive regardless of the plugin skills/ symlinks).
for skill_name in "${SOURCE_SKILLS[@]}"; do
    cp -rL "$REPO_ROOT/$skill_name" "$TMP_PLUGIN/skills/"
done

# Strip non-distributable artifacts from the staged plugin tree before zipping.
# Same set as zip_skill above — baselines/ holds tenant data from the
# baseline_anomaly.py runner, reports/ + charts/ hold per-source CTO outputs.
find "$TMP_PLUGIN" \
    \( -type d -name baselines -o \
       -type d -name __pycache__ -o \
       -type d -name reports -o \
       -type d -name charts \) -prune -exec rm -rf {} + 2>/dev/null || true
find "$TMP_PLUGIN" \
    \( -name '*.pyc' -o -name '.DS_Store' -o -name '*.tmp' -o -name '*.log' -o -name '*.bak' -o -name '*.purgebak' -o -name '*.purgebak-pruned*' -o -name '*.orig' \) \
    -delete 2>/dev/null || true

# Copy credentials example if present
[ -f "$REPO_ROOT/credentials.example.json" ] && cp "$REPO_ROOT/credentials.example.json" "$TMP_PLUGIN/"

(cd "$TMP_PLUGIN" && zip -qr "$PLUGIN_FILE" . \
    --exclude ".git/*" \
    --exclude "*.orig" \
    --exclude "*.bak" \
    --exclude "*.purgebak" \
    --exclude "*.purgebak-pruned*" \
    --exclude ".DS_Store" \
    --exclude "*/__pycache__/*" \
    --exclude "*.pyc" \
    --exclude "*/baselines/*" \
    --exclude "*/reports/*" \
    --exclude "*/charts/*")

# ---------------------------------------------------------------------------
# 3. Copy artifacts to dist/
# ---------------------------------------------------------------------------
echo ""
echo "Copying to dist/..."

if [[ "${1:-}" == "--clean" ]]; then
    echo "  Removing old .skill and .plugin files from dist/"
    rm -f "$DIST_DIR"/*.skill "$DIST_DIR"/*.plugin
fi

mkdir -p "$DIST_DIR"
cp "$TMP_DIST"/*.skill "$TMP_DIST"/*.plugin "$DIST_DIR/"

# ---------------------------------------------------------------------------
# Summary
# ---------------------------------------------------------------------------
echo ""
echo "Done. Contents of dist/:"
ls -lh "$DIST_DIR"

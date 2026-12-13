#!/bin/bash
set -euo pipefail

# Repro for `aube list --prod --json --depth Infinity` missing `path` and `from`
# on dependency entries (breaking electron-builder's PnpmNodeModulesCollector).

AUBE_BIN="${AUBE_BIN:-$(command -v aube || true)}"
PNPM_BIN="${PNPM_BIN:-$(command -v pnpm || true)}"
NODE_BIN="${NODE_BIN:-$(command -v node || true)}"

for tool in "$AUBE_BIN" "$PNPM_BIN" "$NODE_BIN"; do
    if [[ -z "$tool" || ! -x "$tool" ]]; then
        echo "missing required tool: $tool" >&2
        exit 2
    fi
done
if "$PNPM_BIN" --version 2>/dev/null | grep -q aubeshim; then
    echo "PNPM_BIN resolves to aubeshim; use a real pnpm binary" >&2
    exit 2
fi

case_dir="$(cd "$(dirname "$0")" && pwd)"
work="$case_dir/.repro-work"
rm -rf "$work"
mkdir -p "$work/pnpm-proj" "$work/aube-proj"

write_fixture() {
    local dir="$1"
    cat >"$dir/package.json" <<'JSON'
{
  "name": "list-json-repro",
  "version": "1.0.0",
  "dependencies": {
    "debug": "4.4.0",
    "my-ms": "npm:ms@2.1.3"
  },
  "devDependencies": {
    "is-number": "7.0.0"
  }
}
JSON
    cat >"$dir/pnpm-workspace.yaml" <<'YAML'
enableGlobalVirtualStore: false
YAML
}

check_json() {
    local label="$1"
    local dir="$2"
    local json_file="$3"
    "$NODE_BIN" - "$label" "$dir" "$json_file" <<'JS'
const fs = require("fs");
const path = require("path");

const [label, dir, jsonFile] = process.argv.slice(2);
const raw = fs.readFileSync(jsonFile, "utf8");
let parsed;
try {
    parsed = JSON.parse(raw);
} catch (err) {
    console.error(`${label}: invalid JSON: ${err.message}\n${raw}`);
    process.exit(1);
}
if (!Array.isArray(parsed) || parsed.length !== 1) {
    console.error(`${label}: expected 1-element array, got ${raw}`);
    process.exit(1);
}
const root = parsed[0];
if (root.devDependencies) {
    console.error(`${label}: --prod should omit devDependencies`);
    process.exit(1);
}
const checkPkg = (entry, expectedKey, expectedFrom, expectedVersion) => {
    if (!entry) {
        console.error(`${label}: missing entry ${expectedKey}`);
        process.exit(1);
    }
    if (entry.version !== expectedVersion) {
        console.error(`${label}: ${expectedKey} version=${entry.version}, expected ${expectedVersion}`);
        process.exit(1);
    }
    if (entry.from !== expectedFrom) {
        console.error(`${label}: ${expectedKey} from=${JSON.stringify(entry.from)}, expected ${JSON.stringify(expectedFrom)}`);
        process.exit(1);
    }
    if (typeof entry.path !== "string" || !path.isAbsolute(entry.path)) {
        console.error(`${label}: ${expectedKey} missing absolute path (got ${JSON.stringify(entry.path)})`);
        process.exit(1);
    }
    const pkgJsonPath = path.join(entry.path, "package.json");
    if (!fs.existsSync(pkgJsonPath)) {
        console.error(`${label}: ${expectedKey} path does not contain package.json: ${entry.path}`);
        process.exit(1);
    }
    const pkgJson = JSON.parse(fs.readFileSync(pkgJsonPath, "utf8"));
    if (pkgJson.name !== expectedFrom || pkgJson.version !== expectedVersion) {
        console.error(`${label}: ${expectedKey} path points to ${pkgJson.name}@${pkgJson.version}, expected ${expectedFrom}@${expectedVersion}`);
        process.exit(1);
    }
};

const deps = root.dependencies || {};
checkPkg(deps.debug, "debug", "debug", "4.4.0");
checkPkg(deps.debug.dependencies && deps.debug.dependencies.ms, "debug > ms", "ms", "2.1.3");
checkPkg(deps["my-ms"], "my-ms", "ms", "2.1.3");
console.log(`${label}: ok`);
JS
}

write_fixture "$work/pnpm-proj"
(
    cd "$work/pnpm-proj"
    "$PNPM_BIN" install --ignore-scripts >/dev/null
    "$PNPM_BIN" list --prod --json --depth Infinity --silent --loglevel=error >"$work/pnpm.json"
)
if ! check_json "pnpm $("$PNPM_BIN" --version)" "$work/pnpm-proj" "$work/pnpm.json"; then
    echo "control failed" >&2
    exit 2
fi

write_fixture "$work/aube-proj"
(
    cd "$work/aube-proj"
    "$AUBE_BIN" install --ignore-scripts >/dev/null
    "$AUBE_BIN" list --prod --json --depth Infinity --silent --loglevel=error >"$work/aube.json"
)
check_json "aube $("$AUBE_BIN" --version | head -n1)" "$work/aube-proj" "$work/aube.json"

# Scenario 2: workspace member dependency (`app` -> `lib: workspace:*` -> `ms@2.1.3`)
write_ws_fixture() {
    local dir="$1"
    mkdir -p "$dir/packages/app" "$dir/packages/lib"
    cat >"$dir/pnpm-workspace.yaml" <<'YAML'
packages:
  - packages/*
enableGlobalVirtualStore: false
YAML
    cat >"$dir/package.json" <<'JSON'
{"name": "ws-root", "private": true}
JSON
    cat >"$dir/packages/lib/package.json" <<'JSON'
{
  "name": "lib",
  "version": "1.0.0",
  "dependencies": {
    "ms": "2.1.3"
  },
  "devDependencies": {
    "is-number": "7.0.0"
  }
}
JSON
    cat >"$dir/packages/app/package.json" <<'JSON'
{
  "name": "app",
  "version": "1.0.0",
  "dependencies": {
    "lib": "workspace:*"
  }
}
JSON
}

check_ws_json() {
    local label="$1"
    local json_file="$2"
    "$NODE_BIN" - "$label" "$json_file" <<'JS'
const fs = require("fs");
const path = require("path");
const [label, jsonFile] = process.argv.slice(2);
const parsed = JSON.parse(fs.readFileSync(jsonFile, "utf8"));
const app = parsed[0];
const lib = app && app.dependencies && app.dependencies.lib;
if (!lib || lib.from !== "lib" || !path.isAbsolute(lib.path || "")) {
    console.error(`${label}: missing workspace member lib with absolute path: ${JSON.stringify(lib)}`);
    process.exit(1);
}
const ms = lib.dependencies && lib.dependencies.ms;
if (!ms || ms.from !== "ms" || ms.version !== "2.1.3" || !path.isAbsolute(ms.path || "")) {
    console.error(`${label}: missing workspace member transitive dep ms@2.1.3 with path: ${JSON.stringify(lib)}`);
    process.exit(1);
}
if (!fs.existsSync(path.join(ms.path, "package.json"))) {
    console.error(`${label}: ms path missing package.json: ${ms.path}`);
    process.exit(1);
}
if (lib.dependencies["is-number"]) {
    console.error(`${label}: --prod should omit workspace member devDependencies`);
    process.exit(1);
}
console.log(`${label} (workspace): ok`);
JS
}

mkdir -p "$work/pnpm-ws" "$work/aube-ws"
write_ws_fixture "$work/pnpm-ws"
(
    cd "$work/pnpm-ws"
    "$PNPM_BIN" install --ignore-scripts >/dev/null
    "$PNPM_BIN" --filter app list --prod --json --depth Infinity --silent --loglevel=error >"$work/pnpm-ws.json"
)
if ! check_ws_json "pnpm $("$PNPM_BIN" --version)" "$work/pnpm-ws.json"; then
    echo "workspace control failed" >&2
    exit 2
fi

write_ws_fixture "$work/aube-ws"
(
    cd "$work/aube-ws"
    "$AUBE_BIN" install --ignore-scripts >/dev/null
    "$AUBE_BIN" --filter app list --prod --json --depth Infinity --silent --loglevel=error >"$work/aube-ws.json"
)
check_ws_json "aube $("$AUBE_BIN" --version | head -n1)" "$work/aube-ws.json"

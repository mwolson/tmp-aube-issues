#!/bin/bash
set -euo pipefail

# Repro for `strictPeerDependencies: true` rejecting a local `file:` tarball
# peer because aube compares the `file:...tgz` dep_path tail against the peer
# semver range instead of the tarball's manifest version.

AUBE_BIN="${AUBE_BIN:-$(command -v aube || true)}"
PNPM_BIN="${PNPM_BIN:-$(command -v pnpm || true)}"

for tool in "$AUBE_BIN" "$PNPM_BIN" tar; do
    if [[ -z "$tool" ]] || ! command -v "$tool" >/dev/null 2>&1; then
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
mkdir -p "$work/tarball-src/package" "$work/pnpm-proj" "$work/aube-frozen" "$work/aube-fresh"

cat >"$work/tarball-src/package/package.json" <<'JSON'
{
  "name": "react",
  "version": "18.3.1-custom.1",
  "main": "index.js"
}
JSON
echo 'module.exports = { version: "18.3.1-custom.1" };' >"$work/tarball-src/package/index.js"
tar -czf "$work/react-18.3.1-custom.1.tgz" -C "$work/tarball-src" package

write_fixture() {
    local dir="$1"
    cp "$work/react-18.3.1-custom.1.tgz" "$dir/react-18.3.1-custom.1.tgz"
    cat >"$dir/package.json" <<'JSON'
{
  "name": "strict-peer-tarball-repro",
  "version": "1.0.0",
  "private": true,
  "dependencies": {
    "react": "file:./react-18.3.1-custom.1.tgz",
    "use-sync-external-store": "1.2.0"
  }
}
JSON
    cat >"$dir/pnpm-workspace.yaml" <<'YAML'
strictPeerDependencies: true
enableGlobalVirtualStore: false
YAML
}

write_fixture "$work/pnpm-proj"
if ! (cd "$work/pnpm-proj" && "$PNPM_BIN" install --ignore-scripts >/dev/null 2>&1 && "$PNPM_BIN" install --frozen-lockfile --ignore-scripts >/dev/null 2>&1); then
    echo "pnpm control failed" >&2
    exit 2
fi
echo "pnpm $("$PNPM_BIN" --version): fresh and frozen install pass"

write_fixture "$work/aube-frozen"
cp "$work/pnpm-proj/pnpm-lock.yaml" "$work/aube-frozen/pnpm-lock.yaml"
if ! (cd "$work/aube-frozen" && "$AUBE_BIN" install --frozen-lockfile --ignore-scripts); then
    echo "FAIL: aube frozen install rejected local tarball peer" >&2
    exit 1
fi

write_fixture "$work/aube-fresh"
if ! (cd "$work/aube-fresh" && "$AUBE_BIN" install --ignore-scripts); then
    echo "FAIL: aube fresh install rejected local tarball peer" >&2
    exit 1
fi

echo "aube $("$AUBE_BIN" --version | head -n1): frozen and fresh install pass"

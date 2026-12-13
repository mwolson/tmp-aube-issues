# aube issue repros

Minimal repros for aube compatibility issues found while testing
existing npm and Bun projects.

## Open

- [`list-json-dep-paths`](list-json-dep-paths) (observed with aube
  `2.10.0+mwolson.2` and upstream `2.11.3` / `b3373ae8`): `aube list --prod
  --json --depth Infinity` omits `"path"` and `"from"` on direct and transitive
  dependency entries, leaks peer suffixes into transitive `"version"`, and stops
  at workspace member links. `electron-builder`'s `PnpmNodeModulesCollector`
  relies on each node's `path` in isolated installs and silently drops every
  transitive production dependency (for example `debug@4.4.0` -> `ms@2.1.3`).
  pnpm 12.14.0 emits `"from"`, `"version"`, and an absolute `"path"` on every
  dependency and recurses into workspace member dependencies. Upstream issue:
  [#2055 list-json-dep-paths](https://github.com/aubepkg/aube/issues/2055).
  Fork fix in
  [#35 list-json-dep-paths](https://github.com/mwolson/aube/pull/35)
  (`2.11.3+mwolson.1`).

- [`strict-peer-tarball-version`](strict-peer-tarball-version) (observed with
  upstream `2.11.3` / `b3373ae8`): with `strictPeerDependencies: true`, both
  fresh and `--frozen-lockfile` installs reject a required peer satisfied by a
  local `file:` tarball (such as `react@file:./react-18.3.1-custom.1.tgz`
  against `^16.8.0 || ^17.0.0 || ^18.0.0`), because `detect_unmet_peers` only
  reads `LockedPackage.version` for `Directory`, `Link`, and `Portal` sources
  and compares the raw `file:...tgz` path against the semver range. pnpm 12.14.0
  passes both fresh and frozen installs. Upstream issue:
  [#2056 strict-peer-tarball-version](https://github.com/aubepkg/aube/issues/2056).
  Fork fix in
  [#34 tarball-peer-manifest-version](https://github.com/mwolson/aube/pull/34)
  (`2.11.3+mwolson.1`).

- [`npm-lock-new-entry-install-script`](npm-lock-new-entry-install-script)
  (observed with aube `2.8.2`, still present with aube `2.8.4`): new
  `package-lock.json` entries written by `aube add` lack `hasInstallScript`, so a
  later `npm ci` silently skips install scripts such as msw's postinstall.
  [#1846 npm-install-script](https://github.com/aubepkg/aube/pull/1846)
  copies the abbreviated packument's flag, but with the default
  `minimumReleaseAge` aube fetches the full packument, which has `scripts`
  instead. Fixed in fork `2.8.2+mwolson.1`.
  Upstream discussion:
  [#1887 default-settings-install-script](https://github.com/aubepkg/aube/discussions/1887)
  (follow-up to
  [#1824 npm-lock-new-entry-install-script](https://github.com/aubepkg/aube/discussions/1824))

- [`npm-lock-symlinked-workspace-member`](npm-lock-symlinked-workspace-member)
  (observed with aube `2.8.3`, partly fixed in aube `2.8.4`): npm writes entries
  outside `node_modules` that it never installs: an extraneous entry for a member
  reached through a symlinked folder (`"../ext/b"`) or a deleted member
  (`"packages/b"`), both from npm 11.14.1 and older, and, from every npm version,
  an unflagged entry for a member dropped from `workspaces` while its subfolder
  stays a member. Aube `2.8.3` failed every lockfile read with
  `ERR_AUBE_LOCKFILE_PARSE ... could not determine package name`.
  [#1878 npm-extraneous-parse](https://github.com/aubepkg/aube/pull/1878)
  in aube `2.8.4` fixes the read, so frozen installs pass, but `aube add` still drops these entries, which npm keeps.
  Fork fix in
  [#25 npm-lock-symlinked-workspace-member](https://github.com/mwolson/aube/pull/25)
  (`2.8.3+mwolson.4`). Upstream discussion:
  [#1877 npm-lock-symlinked-workspace-member](https://github.com/aubepkg/aube/discussions/1877)

- [`bun-lock-npm-bundled-optional-meta`](bun-lock-npm-bundled-optional-meta)
  (observed with aube `2.8.4` and main `3c226195`, not with released 2.8.3): a
  registry package that bundles an optional dependency gets
  `{ "__aube_npm_bundled_optional": ... }` in its `bun.lock` metadata slot,
  which Bun never writes and drops on its next install. Fork fix in
  [#7 npm-lock-new-entry-metadata](https://github.com/mwolson/aube/pull/7).
  Upstream discussion:
  [#1889 bun-lock-npm-bundled-optional-meta](https://github.com/aubepkg/aube/discussions/1889)
  (follow-up to
  [#1821 npm-lock-peer-entries](https://github.com/aubepkg/aube/discussions/1821))

- [`pnpm-lock-peer-cycle-shape`](pnpm-lock-peer-cycle-shape) (observed with
  aube `2.8.2`, partly fixed in aube `2.8.4`): an unrelated add contextualized a
  cyclic peer provider that pnpm 11.10.0 and 12.14.0 keep bare, changing its
  suffix hash;
  [#1859 peer-cycle-bare](https://github.com/aubepkg/aube/pull/1859)
  fixes that. The provider fixture still fails: aube `2.8.4` collapses a retained optional-peer provider context,
  losing `provider-consumer@1.0.0(provider-peer@2.0.0)`.
  Follow-up for [#1823 pnpm-lock-peer-suffix-shape](https://github.com/aubepkg/aube/discussions/1823).
  Fixed in fork `2.8.2+mwolson.1`.

- [`tarball-transitive-local-dep`](tarball-transitive-local-dep) (observed
  with aube `2.8.2`, partly fixed in aube `2.8.4`): a local tarball's absolute
  `file:` child failed fresh resolution (`cannot be resolved without the parent
  package source root`) even with `block-exotic-subdeps=false`; pnpm 12.14.0, npm
  11.6.2 and Bun 1.4.3 accept it.
  [#1852 tarball-absolute-children](https://github.com/aubepkg/aube/pull/1852)
  fixes the fresh install, but a clean `aube install --frozen-lockfile` from the
  lockfile aube just wrote still leaves `host` without its `child` link
  (`Cannot find module 'child'`). Fixed in fork `2.8.2+mwolson.2`.
  Upstream discussion:
  [#1888 tarball-frozen-file-child](https://github.com/aubepkg/aube/discussions/1888)
  (follow-up to
  [#1830 tarball-transitive-local-dep](https://github.com/aubepkg/aube/discussions/1830))

- [`npm-lock-frozen-member-drift`](npm-lock-frozen-member-drift) (observed with
  `aube 2.8.4 linux-x64 (2026-10-27)`): `aube install --frozen-lockfile` accepts
  an npm lockfile that `npm ci` 11.6.2 rejects with `Missing: c@1.0.0 from lock
  file`, when a workspace member's `name` changes while its folder stays and when
  a dependency-free member joins a project that uses `npm-shrinkwrap.json`.
  Fork fix in
  [#23 npm-lock-new-workspace-member](https://github.com/mwolson/aube/pull/23).
  Upstream discussion:
  [#1890 npm-lock-frozen-member-drift](https://github.com/aubepkg/aube/discussions/1890)

- [`pnpm-peer-rules-parent-selectors`](pnpm-peer-rules-parent-selectors)
  (observed with aube `2.8.4+mwolson.1` and `2.10.0`): with
  `strictPeerDependencies: true`, aube rejects installs that pnpm 12.14.0
  accepts. The case runs three scenarios. A prerelease that falls inside the
  declared peer range (`react@19.0.0-rc.1` for `^19.0.0`) is reported as unmet,
  while pnpm's resolver retries a prerelease as its base release. A
  `peerDependencyRules.allowedVersions` key of the form `parent@range>peer`
  (`use-sync-external-store@1>react`) is ignored. And in a workspace-shaped
  fixture, `use-sync-external-store>react: "*"` does not admit a prerelease
  react. That fixture also has `ws@7>utf-8-validate: "6"` for a provided
  optional peer that is out of range: pnpm rejects the install without that
  rule, and upstream `2.10.0` never reports provided optional peers, so only the
  fork (which reports them as pnpm does) needed the rule. Fresh and
  `--frozen-lockfile` installs both fail.
  Upstream discussion:
  [#1936 pnpm-peer-rules-parent-selectors](https://github.com/aubepkg/aube/discussions/1936).
  Fork fix in
  [#27 pnpm-peer-rules-parent-selectors](https://github.com/mwolson/aube/pull/27)
  (`2.8.4+mwolson.2`; `2.10.0+mwolson.1` follows pnpm's two-stage check).

- [`pnpm-patch-trailing-whitespace-context`](pnpm-patch-trailing-whitespace-context)
  (observed with aube `2.8.4+mwolson.1` and `2.10.0`): a patch whose context
  line lost the trailing space the package file has fails with `error applying
  hunk #1`. pnpm 12.14.0 compares patch lines with trailing whitespace trimmed
  (which is also how an LF patch applies to a CRLF file) and applies it. Seen in
  the wild after an editor stripped trailing whitespace from a committed
  `app-builder-lib` patch.
  Upstream discussion:
  [#1937 pnpm-patch-trailing-whitespace-context](https://github.com/aubepkg/aube/discussions/1937).
  Fork fix in
  [#28 pnpm-patch-trailing-whitespace-context](https://github.com/mwolson/aube/pull/28)
  (`2.8.4+mwolson.2`).

- [`pnpm-lock-optional-peer-suffix-drop`](pnpm-lock-optional-peer-suffix-drop)
  (observed with aube `2.10.0`; `2.9.0`, `2.8.5` and fork `2.8.4+mwolson.2`
  pass): an unrelated `aube add is-number@7.0.0` drops an optional peer binding
  that the lockfile already had. The fixture has `fdir@6.5.0(picomatch@4.0.4)`
  with `picomatch` kept only as an optional-only provider, the state pnpm
  12.14.0 leaves after `pnpm remove picomatch`. pnpm keeps the provider and the
  suffix on a later unrelated add; aube `2.10.0` removes both. pnpm still
  accepts the rewritten lockfile, so the cost is lockfile churn: about 1,830
  lines in one real monorepo. Introduced by upstream #1920
  unused-optional-peers (`16f0f0ac`).
  Upstream discussion:
  [#1938 pnpm-lock-optional-peer-suffix-drop](https://github.com/aubepkg/aube/discussions/1938).
  Fork fix in
  [#30 pnpm-lock-optional-peer-suffix-drop](https://github.com/mwolson/aube/pull/30)
  (`2.10.0+mwolson.1`).

- [`pnpm-lock-settings-config-mismatch`](pnpm-lock-settings-config-mismatch)
  (observed with aube `2.10.0` and `2.10.0+mwolson.1`): aube leaves
  configuration-derived settings out of a fresh `pnpm-lock.yaml`
  (`injectWorkspacePackages`, `addMissingPeerTypes`, `dedupePeers`, a
  nondefault `peersSuffixMaxLength`, and the four keys behind
  `lockfile.includeResolutionSettings`), and keeps a stale value after the
  configuration changes. pnpm 12.14.0 then rejects the lockfile on a frozen
  install with `ERR_PNPM_LOCKFILE_CONFIG_MISMATCH`. The fork writes
  `dedupePeers` and `peersSuffixMaxLength` correctly; the others fail there
  too.
  Upstream discussion:
  [#1946 pnpm-lock-settings-config-mismatch](https://github.com/aubepkg/aube/discussions/1946).

- [`exec-path-command`](exec-path-command) (observed with aube `2.10.0` and
  `2.10.0+mwolson.1`): `aube exec node -p process.version` and
  `aube exec ls package.json` fail with `binary not found`, because `aube exec`
  only runs binaries from `node_modules/.bin`. pnpm 12.14.0 and 11.10.0 run any
  command on PATH with `.bin` prepended, including the `--`, `-r` and
  `--filter` forms.
  Upstream discussion:
  [#1947 exec-path-command](https://github.com/aubepkg/aube/discussions/1947).

- [`gvs-concurrent-link-race`](gvs-concurrent-link-race) (observed with aube
  `2.10.0` and `2.10.0+mwolson.1`): separate projects installing at the same
  moment against one global virtual store can fail with
  `node_modules/is-number: File exists (os error 17)` while creating the
  store's hidden-hoist links. A bounded stress case: it usually fails within
  30 to 45 rounds of eleven concurrent installs on Linux, and a run without a
  failure does not prove the race is gone.
  Upstream discussion:
  [#1948 gvs-concurrent-link-race](https://github.com/aubepkg/aube/discussions/1948).

- [`workspace-peer-provider-unwired`](workspace-peer-provider-unwired)
  (observed with aube `2.10.0` and `2.10.0+mwolson.1`): on a fresh resolve, a
  registry package whose required peer is provided by a `workspace:` dependency
  gets no peer edge. With `strictPeerDependencies: true` the install fails with
  `missing required peer react`; with it off the install succeeds, but the
  package cannot resolve its peer at runtime. pnpm 12.14.0 wires the peer to
  the workspace project (`use-sync-external-store@1.2.0(react@packages+react)`
  with `react: link:packages/react`). Both lockfile names are affected, and a
  lockfile aube wrote keeps the missing edge on later installs. Starting from
  pnpm's lockfile, which records that edge, `aube add` in the app fails with
  `no version of react matches range link+...`, and `aube update` drops the
  edge.
  Upstream discussion:
  [#1945 workspace-peer-provider-unwired](https://github.com/aubepkg/aube/discussions/1945).

- [`remove-workspace-member-dep`](remove-workspace-member-dep) (observed with
  aube `2.10.0` and `2.10.0+mwolson.1`, also present in `2.6.1`):
  `aube remove <pkg>` run inside a workspace member fails with
  `no version of lib matches range workspace:*` when that member also has a
  `workspace:` dependency. No peers are involved. `package.json` is already
  edited when the command fails, so the manifest and `pnpm-lock.yaml` disagree
  afterwards. Without the `workspace:` dependency the removal succeeds but
  leaves a single-project `aube-lock.yaml` inside the member, next to the
  shared root lockfile. Run at the workspace root, the removal re-resolves
  every member, so a member's `ms: ^2.0.0` locked at 2.0.0 moves to 2.1.3.
  pnpm 12.14.0 does none of these. Upstream discussion:
  [#1944 remove-workspace-member-dep](https://github.com/aubepkg/aube/discussions/1944).
  Fork fix in
  [#32 remove-workspace-member-dep](https://github.com/mwolson/aube/pull/32)
  (`2.10.0+mwolson.2`).

## Intentional

Confirmed aube design differences from pnpm (or other managers). Kept for
migration notes; the repro still exits non-zero while the difference holds.

- [`pnpm-min-release-age`](pnpm-min-release-age) (observed with aube
  `1.37.0`, retested on `1.37.0`): aube documents pnpm 11's default
  `minimumReleaseAge: 1440` (24h), but under the default
  `minimumReleaseAgeStrict: false` it still installs an exact pin whose only
  matching version was published "now", and it does not re-verify published
  age for existing lockfile entries. Native pnpm 11 rejects the same tree
  with `ERR_PNPM_NO_MATURE_MATCHING_VERSION` on cold resolve and
  `ERR_PNPM_MINIMUM_RELEASE_AGE_VIOLATION` when reinstalling from a lockfile
  that already pins the young version. Setting `minimumReleaseAgeStrict: true`
  makes aube reject on resolve (`ERR_AUBE_NO_MATURE_MATCHING_VERSION`).
  Maintainer confirmed this is intentional: lockfile pins are authoritative,
  and the age gate applies when resolving a new version rather than
  revalidating existing lock entries; strict mode is the opt-in hard fail on
  fresh resolve. The associated fix PR was closed without merge. The repro uses
  a local mock registry that always reports `publishedAt=now` so the case is
  durable without a same-day public publish. Migration note: projects that
  relied on pnpm 11's default hard age gate should set
  `minimumReleaseAgeStrict: true` (and not expect lockfile re-verification).
  First seen installing `@opencode-ai/sdk@0.0.0-beta-202608061351` in a
  monorepo that relied on the pnpm 11 default age gate (no explicit
  `minimumReleaseAge` key).
  Docs: https://aube.jdx.dev/security,
  https://aube.jdx.dev/settings/#setting-minimumreleaseage,
  https://pnpm.io/supply-chain-security
  Upstream discussion: https://github.com/jdx/aube/discussions/1240
  Closed PR (not merged): https://github.com/jdx/aube/pull/1241

## Fixed

- [`file-dep-peer-link-dangling`](file-dep-peer-link-dangling) (observed with aube `2.7.0`
  through `2.8.2`, fixed in aube `2.8.4`): when a registry package's peer was
  satisfied by a `file:` dependency, aube linked the peer under a name it never
  created, so `require("react")` from `use-sync-external-store` failed in a
  workspace member with and without the global virtual store. Aube `2.8.4` links
  the directory it actually creates. Found in pingdotgg/t3code, where
  `apps/mobile` failed typecheck under aube because
  `@react-navigation/native-stack` could not resolve the `react-native-screens`
  tarball.
  Upstream discussion:
  [#1819 file-dep-peer-link-dangling](https://github.com/aubepkg/aube/discussions/1819)
  Upstream fix:
  [#1850 file-peer-links](https://github.com/aubepkg/aube/pull/1850)

- [`npm-lock-peer-entries`](npm-lock-peer-entries) (observed with aube `2.8.2`, fixed in aube
  `2.8.4`): `aube add` dropped or rewrote npm `package-lock.json` entries for
  peer dependencies, so `npm ci` failed with
  `Missing: react@19.3.1 from lock file` when `react` was only an auto-installed
  peer of `react-dom`. Aube `2.8.4` keeps the existing entries and their
  `"peer": true` flags. Found in a private React frontend, where a two-package
  dev add changed 27 of 233 existing entries.
  Upstream discussion:
  [#1821 npm-lock-peer-entries](https://github.com/aubepkg/aube/discussions/1821)
  Upstream fix:
  [#1851 npm-existing-entries](https://github.com/aubepkg/aube/pull/1851)

- [`pnpm-lock-peer-suffix-shape`](pnpm-lock-peer-suffix-shape) (observed with aube `2.8.2`, fixed in
  aube `2.8.4`): aube wrote different peer suffixes than pnpm for a peer aliased
  to another package and for an out-of-range optional peer that was provided.
  Aube `2.8.4` uses the aliased provider's registry name and includes the
  provided optional peer. In pingdotgg/t3code one `aube add` in `apps/mobile`
  used to rewrite about 1,300 lines of peer suffixes.
  Upstream discussion:
  [#1823 pnpm-lock-peer-suffix-shape](https://github.com/aubepkg/aube/discussions/1823)
  Upstream fix:
  [#1849 peer-suffix-rules](https://github.com/aubepkg/aube/pull/1849)

- [`pnpm12-package-manager-document-drop`](pnpm12-package-manager-document-drop) (observed with aube `2.8.2`,
  fixed in aube `2.8.4`): pnpm 12 writes `pnpm-lock.yaml` as two YAML documents
  when `package.json` has a `packageManager` field, and `aube add` wrote only
  the project document, so pnpm 12.14.0 `install --frozen-lockfile` failed with
  `ERR_PNPM_FROZEN_LOCKFILE_WITH_OUTDATED_LOCKFILE`. Aube `2.8.4` keeps the
  leading document. Found in pingdotgg/t3code.
  Upstream discussion:
  [#1822 pnpm12-package-manager-document-drop](https://github.com/aubepkg/aube/discussions/1822)
  Upstream fix:
  [#1842 pnpm-bootstrap-document](https://github.com/aubepkg/aube/pull/1842)

- [`workspace-root-bin-path`](workspace-root-bin-path) (observed with aube `2.8.2`, fixed in aube
  `2.8.4`): `aube run` in a workspace member did not put the workspace root's
  `node_modules/.bin` on the script's `PATH`, so a member script calling a root
  command failed with `command not found`. pnpm documents and does this. Aube
  `2.8.4` adds the root's `.bin` after the member's own. Found in
  pingdotgg/t3code, where `apps/mobile`'s `test` script calls `vp` from the
  root's `vite-plus`.
  Upstream discussion:
  [#1820 workspace-root-bin-path](https://github.com/aubepkg/aube/discussions/1820)
  Upstream fix:
  [#1845 root-bins-path](https://github.com/aubepkg/aube/pull/1845)

- [`npm-lock-new-entry-libc`](npm-lock-new-entry-libc) (observed with aube `2.8.3`, fixed in aube
  `2.8.4`): new `package-lock.json` entries always got `libc`, which npm 11.10.1
  and older omit and strip again on their next write. Aube `2.8.4` writes it only
  if the lockfile already uses it or `packageManager` is `npm@11.11.0` or later.
  Upstream discussion:
  [#1824 npm-lock-new-entry-install-script](https://github.com/aubepkg/aube/discussions/1824)
  Upstream fix:
  [#1874 npm-libc-rule](https://github.com/aubepkg/aube/pull/1874)

- [`npm-lock-new-workspace-member`](npm-lock-new-workspace-member) (observed with aube `2.8.3`, fixed in
  aube `2.8.4`): after a new member joined an npm workspace, `aube install` wrote
  nothing for a member without dependencies (`npm ci`:
  `Missing: b@1.0.0 from lock file`), and a member with dependencies got `name`
  added and `os`/`cpu` left out compared with npm 11.6.2. Aube `2.8.4` records the
  member and copies npm's entry shape.
  Upstream discussion:
  [#1875 npm-lock-new-workspace-member](https://github.com/aubepkg/aube/discussions/1875)
  Upstream fix:
  [#1876 npm-empty-members](https://github.com/aubepkg/aube/pull/1876)

- [`npm-lock-bundled-entries`](npm-lock-bundled-entries) (observed with aube `2.8.2`, fixed in aube
  `2.8.4`): an unrelated `aube add` dropped an existing entry's
  `bundleDependencies`, so npm treated the bundled `tslib` as an ordinary
  dependency and `npm ci` failed with `Missing: tslib@2.8.1 from lock file`; a
  second fixture lost valid nested placements.
  Upstream discussion:
  [#1821 npm-lock-peer-entries](https://github.com/aubepkg/aube/discussions/1821)
  Upstream fix:
  [#1851 npm-existing-entries](https://github.com/aubepkg/aube/pull/1851)

- [`npm-lock-optional-orphan`](npm-lock-optional-orphan) (observed with aube `2.8.2` and `2.8.3`,
  fixed in aube `2.8.4`): an unrelated `aube add` dropped an existing nested
  optional entry that npm 11.6.2 keeps
  (`@rolldown/binding-wasm32-wasi/node_modules/@emnapi/wasi-threads`, left
  unreferenced after npm itself updated a shared dependency), and `npm ci` then
  rejected the lockfile. Found in a private npm 11.6.2 project.
  Upstream discussion:
  [#1841 npm-lock-optional-orphan](https://github.com/aubepkg/aube/discussions/1841)
  Upstream fix:
  [#1851 npm-existing-entries](https://github.com/aubepkg/aube/pull/1851)

- [`npm-lock-nested-peer-drop`](npm-lock-nested-peer-drop) (observed with aube `2.8.2` and `2.8.3`,
  fixed in aube `2.8.4`): with two installed copies of `ajv`, an unrelated
  `aube add` removed `"peer": true` from the nested
  `schema-utils/node_modules/ajv` copy. npm 11.6.2 keeps the flag.
  Upstream discussion:
  [#1821 npm-lock-peer-entries](https://github.com/aubepkg/aube/discussions/1821)
  Upstream fix:
  [#1851 npm-existing-entries](https://github.com/aubepkg/aube/pull/1851)

- [`npm-lock-nested-peer-add`](npm-lock-nested-peer-add) (observed with aube `2.8.2` and `2.8.3`,
  fixed in aube `2.8.4`): with two installed copies of `picomatch` carrying
  different peer flags, an unrelated `aube add` removed `"peer": true` from
  tinyglobby's copy. npm 11.6.2 keeps both copies as they were.
  Upstream discussion:
  [#1821 npm-lock-peer-entries](https://github.com/aubepkg/aube/discussions/1821)
  Upstream fix:
  [#1851 npm-existing-entries](https://github.com/aubepkg/aube/pull/1851)

- [`npm-lock-package-workspaces`](npm-lock-package-workspaces) (observed with aube `2.8.2` and `2.8.3`,
  fixed in aube `2.8.4`): an unrelated `aube add` removed the `workspaces` array
  that npm records on an installed package's own entry (`vitefu`). npm 11.6.2
  keeps it.
  Upstream discussion:
  [#1821 npm-lock-peer-entries](https://github.com/aubepkg/aube/discussions/1821)
  Upstream fix:
  [#1851 npm-existing-entries](https://github.com/aubepkg/aube/pull/1851)

- [`pnpm-lock-rewrite-metadata`](pnpm-lock-rewrite-metadata) (observed with aube `2.8.2`, fixed in aube
  `2.8.4`): `aube add` dropped pnpm 12's `settings.peersSuffixMaxLength`, so
  `pnpm install --frozen-lockfile` failed with
  `ERR_PNPM_LOCKFILE_CONFIG_MISMATCH`, and lost local tarball
  `version`/`integrity` and `bundledDependencies`.
  Upstream discussion:
  [#1825 pnpm-lock-rewrite-metadata](https://github.com/aubepkg/aube/discussions/1825)
  Upstream fix:
  [#1857 pnpm-rewrite-metadata](https://github.com/aubepkg/aube/pull/1857)

- [`npm-workspace-local-dir-spec`](npm-workspace-local-dir-spec) (observed with aube `2.8.2`, fixed in aube
  `2.8.4`): a fresh npm workspace install wrote `leaf: file+<hash>` for a local
  package's absolute `file:` dependency, and aube's own frozen install then
  rejected the lockfile with `manifest adds leaf@file:<path>`. npm 11.6.2 keeps
  the declared spec.
  Upstream discussion:
  [#1826 npm-workspace-local-dir-spec](https://github.com/aubepkg/aube/discussions/1826)
  Upstream fix:
  [#1855 npm-local-specs](https://github.com/aubepkg/aube/pull/1855)

- [`npm-linked-dir-tarball-child`](npm-linked-dir-tarball-child) (observed with aube `2.8.2`, fixed in aube
  `2.8.4`): after a clean frozen install from `package-lock.json`, a
  `file:`-linked directory could not load its local tarball dependency
  (`MODULE_NOT_FOUND`), although the install exited 0. npm 11.6.2 loads it after
  `npm ci`.
  Upstream discussion:
  [#1827 npm-linked-dir-tarball-child](https://github.com/aubepkg/aube/discussions/1827)
  Upstream fix:
  [#1848 linked-dir-deps](https://github.com/aubepkg/aube/pull/1848)

- [`bun-reload-member-peer`](bun-reload-member-peer) (observed with aube `2.8.2`, fixed in aube
  `2.8.4`): a clean frozen `bun.lock` install switched a workspace member's
  consumer from the member's React 19 peer to root React 18. Bun 1.4.3 keeps
  19.0.0.
  Upstream discussion:
  [#1828 bun-reload-member-peer](https://github.com/aubepkg/aube/discussions/1828)
  Upstream fix:
  [#1847 bun-member-peers](https://github.com/aubepkg/aube/pull/1847)

- [`bun-native-relative-tarball`](bun-native-relative-tarball) (observed with aube `2.8.2`, fixed in aube
  `2.8.4`): a frozen import of a native `bun.lock` resolved a member's hoisted
  `../../consumer.tgz` from the project root and failed before linking. Bun 1.4.3
  fresh and frozen installs pass.
  Upstream discussion:
  [#1829 bun-native-relative-tarball](https://github.com/aubepkg/aube/discussions/1829)
  Upstream fix:
  [#1844 bun-hoisted-tarballs](https://github.com/aubepkg/aube/pull/1844)

- [`bun-lock-absolute-dir-ident`](bun-lock-absolute-dir-ident) (observed with aube `2.8.2`, fixed in aube
  `2.8.4`): once a tarball's absolute directory child resolved, aube wrote an
  absolute `bun.lock` folder identifier that Bun 1.4.3 rejects as unsafe in a
  hoisted frozen install. Aube `2.8.4` writes the identifier relative to the
  lockfile. The rest of that discussion stays open as
  [`tarball-transitive-local-dep`](tarball-transitive-local-dep).
  Upstream discussion:
  [#1830 tarball-transitive-local-dep](https://github.com/aubepkg/aube/discussions/1830)
  Upstream fix:
  [#1854 bun-folder-idents](https://github.com/aubepkg/aube/pull/1854)

- [`npm-lock-absolute-dir-key`](npm-lock-absolute-dir-key) (observed with aube `2.8.2`, fixed in aube
  `2.8.4`): an absolute `file:` directory dependency got its absolute path as the
  `package-lock.json` target key and `resolved`, and `npm ci` failed with
  `EUSAGE`. npm 11.6.2 writes the root-relative key.
  Upstream discussion:
  [#1831 npm-lock-absolute-dir-key](https://github.com/aubepkg/aube/discussions/1831)
  Upstream fix:
  [#1853 npm-absolute-keys](https://github.com/aubepkg/aube/pull/1853)

- [`lockfile-dir-workspace-importers`](lockfile-dir-workspace-importers) (observed with aube `2.8.2`, fixed in
  aube `2.8.4`): a workspace using `--lockfile-dir=locks` wrote its lockfile, then
  its next frozen install exited 11 because aube treated the `apps/app` member it
  had just written as another project; a native npm or Bun lockfile moved into
  `locks/` was rejected because its implicit `.` root looked foreign. Native pnpm
  12.14.0 passes the workspace lifecycle.
  Upstream discussion:
  [#1832 lockfile-dir-workspace-importers](https://github.com/aubepkg/aube/discussions/1832)
  Upstream fix:
  [#1856 lockfile-dir-workspaces](https://github.com/aubepkg/aube/pull/1856)

- [`hidden-hoist-version-choice`](hidden-hoist-version-choice) (observed
  with aube `2.8.1`, fixed in aube `2.8.2`): when two versions of a package
  were in the graph, aube's hidden hoist (`node_modules/.aube/node_modules`)
  linked the version whose dep path sorted first, while pnpm links the one
  closest to an importer. With root dependencies `is-even@1.0.0` and
  `is-odd@3.0.1`, aube hoisted `is-number@3.0.0` (depth 2) where pnpm 11.10.0
  and 12.14.0 hoist `is-number@6.0.0` (depth 1), so an undeclared
  `require("is-number")` inside `is-even` got a different major version. aube
  also hidden-hoisted the root's own direct dependencies. Aube `2.8.2` hoists
  the shallowest version (ties go to the dep path that sorts first) and leaves
  the root's direct dependencies out. Found in pingdotgg/t3code, where
  `@voidzero-dev/vite-plus-core` 1.3.0 imports `rolldown` without declaring
  it: aube hoisted `rolldown@1.0.0-rc.17` instead of pnpm's `1.2.5`, so Vite+
  bundled with a different rolldown and `apps/web/src/bundledDev.test.ts`
  failed. A frozen aube `2.8.2` install of the t3code tree hoists `1.2.5`, and
  that test passes.
  Upstream discussion:
  [#1811 hidden-hoist-version-choice](https://github.com/aubepkg/aube/discussions/1811)
  Upstream fix:
  [#1815 hidden-hoist-shallowest](https://github.com/aubepkg/aube/pull/1815)

- [`npm-lock-entry-rewrite`](npm-lock-entry-rewrite) (observed with aube
  `2.8.1`, fixed in aube `2.8.2`): when `aube add` rewrote an npm
  `package-lock.json`, it rewrote every existing entry: it moved
  `"dev": true` after `license` and `funding`, dropped `type` from `funding`
  objects, and cut `fast-uri`'s two-entry `funding` array to the first URL.
  npm 10.8.2 and 11.19.1 leave all 5 existing entries untouched on the same
  add. Aube `2.8.2` keeps npm's key order and the full `funding` value, so the
  case's add leaves all 5 entries unchanged. A newly resolved package with
  funding is still written as `{"url": ...}`. Found in a private React frontend.
  Upstream discussion:
  [#1810 npm-lock-entry-rewrite](https://github.com/aubepkg/aube/discussions/1810)
  Upstream fix:
  [#1814 npm-lock-preserve-entries](https://github.com/aubepkg/aube/pull/1814)

- [`pnpm-catalog-ranged-override-specifier`](pnpm-catalog-ranged-override-specifier)
  (observed with aube `2.7.2` and `2.8.1`, fixed in aube `2.8.2`): with
  `catalog: { is-odd: 3.0.1 }`, `overrides: { "is-odd@^3": "catalog:" }`, and
  a root dependency `"is-odd": "catalog:"`, aube wrote the importer
  `specifier` as `3.0.1`. pnpm 11.10.0 and 12.14.0 keep `'catalog:'` and
  rejected the aube-written lockfile in `install --frozen-lockfile` with
  `ERR_PNPM_OUTDATED_LOCKFILE`. Aube `2.8.2` matches override selectors
  against the manifest text as pnpm does, so a ranged override no longer
  applies to a `catalog:` dependency; it keeps `specifier: 'catalog:'` and
  pnpm 12.14.0 frozen-installs the result. Catalog entries referenced only by
  an override value are no longer written to `catalogs:`. Found in
  pingdotgg/t3code, where `"undici@^8": "catalog:"` made pnpm reject the
  lockfile after an `aube add` in `apps/mobile`.
  Upstream discussion:
  [#1809 pnpm-catalog-ranged-override-specifier](https://github.com/aubepkg/aube/discussions/1809)
  Upstream fix:
  [#1816 catalog-ranged-override-specifier](https://github.com/aubepkg/aube/pull/1816)

- [`empty-ci-env-is-ci`](empty-ci-env-is-ci) (observed with aube `2.7.2`,
  fixed in aube `2.8.1`): aube used to treat `CI=` (set but empty) as CI, so
  `install` defaulted to `--frozen-lockfile` and the global virtual store
  turned off. With a stale lockfile, `CI= aube install` failed while an unset
  `CI` updated the lockfile. pnpm 12.14.0 treats `CI=` as not CI. Aube `2.8.1`
  does the same; `CI=0` and `CI=false` still count as CI. Found when a
  benchmark script set `CI=` to clear it, and aube quietly installed every
  project without the global virtual store.
  Upstream discussion:
  [#1776 empty-ci-env-is-ci](https://github.com/aubepkg/aube/discussions/1776)
  Upstream fix:
  [#1786 empty-ci-env](https://github.com/aubepkg/aube/pull/1786)

- [`file-dep-peer-reresolve`](file-dep-peer-reresolve) (observed with aube
  `1.41.0`, fixed in aube `2.8.1`): when a direct `file:` dependency
  satisfied a registry package's peer, aube could not re-resolve the tree. A
  fresh `aube install` worked, but the next `aube add is-number@7.0.0` failed
  with `ERR_AUBE_BLOCKED_EXOTIC_SUBDEP`, or with `ERR_AUBE_REGISTRY_ERROR`
  under `blockExoticSubdeps=false`. Aube `2.8.1` no longer treats the locked
  peer edge as a transitive local source, so the add succeeds from both aube-
  and pnpm-written lockfiles. Found in pingdotgg/t3code, where
  `apps/mobile` depends on a `react-native-screens` tarball that
  `@react-navigation/native-stack` peers on.
  Upstream discussion:
  [#1773 file-dep-peer-reresolve](https://github.com/aubepkg/aube/discussions/1773)
  Upstream fix:
  [#1775 npm-optional-file-peers](https://github.com/aubepkg/aube/pull/1775)

- [`install-force-noop`](install-force-noop) (observed with aube `2.7.2`,
  fixed in aube `2.8.1`): `aube install --force` used to print
  `Already up to date` and skip the reinstall when `node_modules/.aube-state`
  looked fresh, so a file deleted from `node_modules` stayed missing. Aube
  `2.8.1` re-materializes every linked package, matching pnpm 12.14.0
  `install --force`. Found while relinking checkouts after moving `storeDir`.
  Upstream discussion:
  [#1777 install-force-noop](https://github.com/aubepkg/aube/discussions/1777)
  Upstream fix:
  [#1789 install-force-relink](https://github.com/aubepkg/aube/pull/1789)

- [`nonmember-subdir-installs-workspace-root`](nonmember-subdir-installs-workspace-root)
  (observed with aube `2.7.2`, fixed in aube `2.8.1`): running
  `aube install` in a project below a settings-only `aube-workspace.yaml` or
  `pnpm-workspace.yaml` (no `packages` list) used to install the ancestor
  root instead. Aube `2.8.1` installs the subdirectory on its own, as pnpm
  12.14.0 does, and adds `--ignore-workspace`. Found in a repo that keeps
  vendored grammar checkouts as submodules, where `npm ci` in one of them,
  routed to aube, rebuilt the parent repo's `node_modules`.
  Upstream discussion:
  [#1778 nonmember-subdir-installs-workspace-root](https://github.com/aubepkg/aube/discussions/1778)
  Upstream fix:
  [#1787 nonmember-workspace](https://github.com/aubepkg/aube/pull/1787)

- [`npm-lock-optional-flag-drop`](npm-lock-optional-flag-drop) (observed
  with aube `1.41.0`, fixed in aube `2.8.1`): when `aube add` rewrote an npm
  `package-lock.json`, it dropped `"optional": true` from every `esbuild`
  platform package and `"hasInstallScript": true` from `esbuild`, so npm
  10.8.2 `npm ci` failed with `EBADPLATFORM`. Aube `2.8.1` keeps both flags,
  and npm 10.9.4 `ci` accepts the result. The field reordering and dropped
  `funding.type` seen in the same report are still open as
  [`npm-lock-entry-rewrite`](npm-lock-entry-rewrite) (upstream discussion
  [#1810 npm-lock-entry-rewrite](https://github.com/aubepkg/aube/discussions/1810)).
  Upstream discussion:
  [#1774 npm-lock-optional-flag-drop](https://github.com/aubepkg/aube/discussions/1774)
  Upstream fix:
  [#1775 npm-optional-file-peers](https://github.com/aubepkg/aube/pull/1775)

- [`dir-flag-ancestor-package-json`](dir-flag-ancestor-package-json)
  (observed with aube `2.7.0`, fixed in aube `2.7.1`, retested on `2.7.2`
  and `2.8.0`): `aube add <spec> -C <dir>` (also `--dir` and the npm-style
  `--prefix`) used to write the dependency to the nearest ancestor
  `package.json` when `<dir>` had none, leaving `<dir>` empty. pnpm 12.11.2
  `add --dir <dir>` creates `<dir>/package.json` and installs there, and npm
  treats an explicit `--prefix` the same way. Aube `2.7.1` treats the flag as
  the exact project directory for `add`; other commands still walk up from
  it. Found through `npm install --prefix <staging-dir> <pkg>@<version>` tool
  installers under aubeshim, which edited the enclosing project instead of
  the staging dir.
  Upstream discussion:
  [#1749 dir-flag-walkup](https://github.com/aubepkg/aube/discussions/1749)
  Upstream fix:
  [#1751 add-exact-dir](https://github.com/aubepkg/aube/pull/1751)

- [`filter-root-project`](filter-root-project) (observed with aube `2.7.0`,
  fixed in aube `2.7.2`, retested on `2.7.2` and `2.8.0`): `aube --filter
  <name>` could not select the root project by name. In a single-package
  project it failed with `--filter requires a workspace root`, and in a pnpm
  workspace `--filter root` failed with `did not match any workspace
  package`. pnpm 12.11.2 runs the root project's script in both cases. Aube
  `2.7.2` lets an explicit `--filter <name>` (or `--filter ./`) select the
  root project; `-r` and `--filter '*'` still exclude it, as in pnpm. Found
  through aubeshim routing `bun run --filter <pkg> <script>` to aube.
  Upstream discussion:
  [#1753 filter-root-project](https://github.com/aubepkg/aube/discussions/1753)
  Upstream fix:
  [#1754 root-project-filter](https://github.com/aubepkg/aube/pull/1754)

- [`pack-files-glob`](pack-files-glob) (observed with aube `2.7.0`, fixed in
  aube `2.7.1`, retested on `2.7.2` and `2.8.0`): `aube pack` used to select
  different files than npm 11.19.0 for three `files` patterns.
  `["lib", "!**/__tests__"]` failed with a glob syntax error,
  `["lib", "!lib/__tests__"]` ignored the negation, and `["lib/**"]` dropped
  `lib/index.js`. Aube `2.7.1` applies `!` entries as exclusions and matches
  files under a trailing `dir/**`. The repro sorts aube's file list with
  `LC_ALL=C` so it compares against npm's codepoint order. Found packing
  `react-native-enriched-markdown`.
  Upstream discussion:
  [#1750 pack-files-glob](https://github.com/aubepkg/aube/discussions/1750)
  Upstream fix:
  [#1752 pack-files-negation](https://github.com/aubepkg/aube/pull/1752)

- [`pnpm-workspace-link-version`](pnpm-workspace-link-version) (observed with
  aube `2.7.0`, also 2.6.1 and 1.41.0, fixed in aube `2.7.1`, retested on
  `2.7.2` and `2.8.0`): when aube wrote `pnpm-lock.yaml`, it recorded
  `workspace:*` dependencies by the workspace package's version
  (`version: 1.2.3`) instead of pnpm's `link:../shared`, and a `file:`
  package's workspace peer as `1.2.3` instead of `link:packages/shared`, so
  pnpm frozen installs failed with `ERR_PNPM_LOCKFILE_MISSING_DEPENDENCY`.
  Aube `2.7.1` writes `link:` paths, member-relative in importers and
  root-relative for snapshot edges; pnpm 11.10.0 and 12.14.0 frozen-install
  the result. Found when one unrelated dependency added in pingdotgg/t3code
  made aube rewrite about 1,650 lockfile lines.
  Upstream discussion:
  [#1718 workspace-link-version](https://github.com/aubepkg/aube/discussions/1718)
  Upstream fix:
  [#1719 workspace-link-lockfile](https://github.com/aubepkg/aube/pull/1719)

- [`file-dep-workspace-peer-link`](file-dep-workspace-peer-link) (observed
  with aube `2.6.1`, fixed in aube `2.7.0`, retested on `2.7.0`): a `file:`
  directory dependency that peers on a workspace package could not resolve
  it. From a pnpm-written lockfile, aube linked the peer to a
  `@x+shared@link+packages+shared` virtual-store entry it never created;
  from its own lockfile it wrote no peer link. Native pnpm 12.8.1 links the
  workspace package. Aube `2.7.0` reads a `file:` package's
  `peerDependencies` and resolves pnpm's `link:` snapshot edge to the
  workspace package, so the pnpm control, the frozen install from pnpm's
  lockfile, and the fresh aube install all pass. A required peer that nothing
  in scope provides is still not auto-installed. Found with
  `@t3tools/mobile-markdown-text` in pingdotgg/t3code, whose mobile typecheck
  now passes under a plain aube install.
  Upstream discussion:
  [#1677 file-dep-workspace-peer](https://github.com/aubepkg/aube/discussions/1677)
  Upstream fix:
  [#1679 file-dep-workspace-peer](https://github.com/aubepkg/aube/pull/1679)

- [`pnpm-patch-peer-suffix-drop`](pnpm-patch-peer-suffix-drop) (observed with
  aube `2.6.1`, fixed in aube `2.7.0`, retested on `2.7.0`): after unrelated
  manifest drift, a non-frozen aube install used to rewrite the pnpm
  lockfile's peer-suffixed snapshot keys without the patched peer's hash.
  pnpm 11.10.0 writes `react-dom@19.1.0(react@19.1.0(patch_hash=...))`;
  aube wrote `react-dom@19.1.0(react@19.1.0)`, which names no snapshot in the
  lockfile, and pnpm never restored the hashes. In pingdotgg/t3code one aube
  install rewrote about 1,600 lockfile lines, including 93 `effect` peer
  suffixes. The `pnpm-patch-reresolve-drop` fix had kept the patched
  packages' own identities but not peer references to them. Aube `2.7.0`
  preserves patched peer identities in importer versions, snapshot keys, and
  dependency references; the t3code lockfile keeps every hashed `effect` peer
  suffix after a non-frozen install.
  Upstream discussion:
  [#1029 non-frozen-reresolve-patch-metadata](https://github.com/aubepkg/aube/discussions/1029)
  ([follow-up comment](https://github.com/aubepkg/aube/discussions/1029#discussioncomment-18743723))
  Upstream fix:
  [#1685 patched-peer-hashes](https://github.com/aubepkg/aube/pull/1685)

- [`pnpm-patch-missing-eof-marker-hunk-heading`](pnpm-patch-missing-eof-marker-hunk-heading)
  (observed with aube `2.2.17` through `2.6.1`, fixed in aube `2.7.0`,
  retested on `2.7.0`): the missing EOF marker fix from
  [#1515 missing-eof-marker](https://github.com/aubepkg/aube/pull/1515) still
  failed with `error applying hunk #1` when git wrote a section heading after
  the hunk's second `@@`. The retry re-rendered the patch with diffy 0.5.2,
  which emitted the heading with an extra blank line that re-parsed as
  context. Native pnpm 12.8.1 applies it. Aube `2.7.0` writes the `@@`
  headers itself on retry, so all three variants apply. The original
  `react-native-keyboard-controller@1.21.13` patch from pingdotgg/t3code (53
  headed hunks, no EOF markers) also installs.
  Upstream discussion:
  [#1676 heading-eof-marker](https://github.com/aubepkg/aube/discussions/1676)
  Upstream fix:
  [#1678 heading-eof-marker](https://github.com/aubepkg/aube/pull/1678)

- [`removed-dep-stale-bin-shim`](removed-dep-stale-bin-shim) (observed with
  aube `2.6.0`, fixed in aube `2.7.0`, retested on `2.7.0`): removing
  `semver` used to leave its `.bin` shim behind through `aube remove`, a
  manifest edit followed by install, or an updated manifest and lockfile
  copied over an existing install. Once the seven-day orphan-cache retention
  expired, install removed the virtual-store entry but kept the shim, and
  `aube run` failed with `MODULE_NOT_FOUND` instead of using the replacement
  command on PATH. Only `aube ci` cleaned it up. Aube `2.7.0` prunes `.bin`
  commands the current graph no longer claims right after linking, so all
  six cases (three removal paths, global virtual store on and off) drop the
  shim and fall back to PATH.
  Upstream discussion:
  [#1672 stale-bin-shim](https://github.com/aubepkg/aube/discussions/1672)
  Upstream fix:
  [#1673 prune-stale-bin-shims](https://github.com/aubepkg/aube/pull/1673)

- [`pnpm-patch-missing-eof-marker`](pnpm-patch-missing-eof-marker)
  (observed with aube `2.2.13`, fixed in aube `2.2.14`, retested on
  `2.2.16`): a patch whose final context line lacks the canonical
  `\ No newline at end of file` annotation used to fail against an
  unterminated file with `error applying hunk #1`. Native pnpm `11.10.0`
  and `12.3.4` apply it and preserve the absent newline. Aube `2.2.14`
  retries with an EOF annotation on matching final context, so both the
  canonical and missing-marker variants now pass, including exact
  output-byte assertions. Reduced to a two-line local package with no
  registry dependencies. First seen applying
  `react-native-keyboard-controller@1.21.13` in pingdotgg/t3code.
  Upstream discussion:
  [#1514 missing-eof-marker](https://github.com/aubepkg/aube/discussions/1514)
  Upstream fix:
  [#1515 missing-eof-marker](https://github.com/aubepkg/aube/pull/1515)

- [`pnpm-catalog-override-lock-write`](pnpm-catalog-override-lock-write)
  (observed with aube `1.41.0`, fixed in aube `2.0.1`, retested on
  `2.2.0`): pnpm 11 stores catalog-resolved override values in
  `pnpm-lock.yaml` (`overrides: { is-number: 7.0.0 }` and importer
  `specifier: 7.0.0`) even when `pnpm-workspace.yaml` and `package.json` say
  `catalog:`. Aube already accepted that pnpm-written shape on frozen install
  (discussion #174 catalog-override-read / PR #249 catalog-override-read).
  When aube wrote the lockfile (`add` or a non-frozen install after a
  manifest change) it stored the raw `catalog:` string in both fields.
  Official pnpm then failed frozen CI with
  `ERR_PNPM_LOCKFILE_CONFIG_MISMATCH`, and after restoring only the overrides
  map it still failed with `ERR_PNPM_OUTDATED_LOCKFILE`
  (`lockfile: catalog:, manifest: 7.0.0`). Aube frozen-installed its own
  rewrite. Aube `2.0.1` expands catalog overrides in pnpm lockfile output
  and records the override-applied importer specifier, while keeping raw
  `catalog:` when no override fires. Native pnpm frozen-installs the
  rewritten lockfile. First seen adding `@opencode-ai/client` in
  pingdotgg/t3code #5251 opencode-client.
  Docs: https://aube.jdx.dev/package-manager/lockfiles,
  https://aube.jdx.dev/package-manager/workspaces,
  https://pnpm.io/catalogs
  Related:
  [#174 catalog-override-read](https://github.com/jdx/aube/discussions/174) /
  [#249 catalog-override-read](https://github.com/jdx/aube/pull/249)
  (read path only)
  Upstream discussion: https://github.com/jdx/aube/discussions/1343
  Upstream fix: https://github.com/jdx/aube/pull/1344

- [`isolated-patched-gvs-stale-identity`](isolated-patched-gvs-stale-identity)
  (observed with aube `1.40.0`, fixed in aube `1.41.0`, retested on
  `1.41.0`): isolated installs with the default-on global virtual store used
  to leave a third-party package's sibling `node_modules/<dep>` pointing at a
  different store identity than the project importer. A warm `aube install`
  did not rewrite that nested GVS link, while
  `--disable-global-virtual-store` repaired it. Aube `1.41.0` now reconciles
  stale, missing, and incorrectly targeted nested links during warm installs
  and GVS cache hits. First seen
  when a patched `effect@4.0.0-beta.103` existed as both
  `effect@4.0.0-beta.103-<hash>` and
  `effect@4.0.0-beta.103_patch_hash=...` and Rolldown inlined both,
  splitting Effect's pre-response WeakMap. Native pnpm `11.21.0`
  isolated keeps one `is-number@7.0.0_patch_hash=...` identity for the
  app and `to-regex-range`. Distinct from
  [`hoisted-workspace-shared-dep-realpath`](hoisted-workspace-shared-dep-realpath)
  (hoisted, same version, fixed in `1.38.1`) and from
  [`metro-gvs-package-resolve`](metro-gvs-package-resolve) (Metro file
  map, not Node identity).
  Docs: https://aube.jdx.dev/package-manager/global-virtual-store,
  https://aube.jdx.dev/package-manager/node-modules
  Related:
  [#1242 hoisted-shared-realpath](https://github.com/jdx/aube/discussions/1242) /
  [#1243 workspace-hoisted-planner](https://github.com/jdx/aube/pull/1243)
  Upstream discussion: https://github.com/jdx/aube/discussions/1298
  Upstream fix: https://github.com/jdx/aube/pull/1299

- [`metro-gvs-package-resolve`](metro-gvs-package-resolve) (observed with aube
  `1.40.0`, fixed in aube `1.41.0`, retested on `1.41.0`): isolated installs
  with the default-on global virtual store
  make `node_modules/<pkg>` a symlink whose realpath is
  `$XDG_CACHE_HOME/aube/virtual-store/...`. Node resolves that package.
  Metro 0.84.4 does not: `Metro.buildGraph` reports
  `Unable to resolve module is-number` and, if `extraNodeModules` points
  at the realpath, lists that GVS path as an extra search directory and
  still fails. Adding the GVS package realpath to Metro `watchFolders`
  fixes it. `aube install --disable-global-virtual-store` and
  `node-linker=hoisted` keep the realpath inside the project and Metro
  succeeds. Native pnpm `11.21.0` isolated also succeeds because
  `.pnpm/` stays in the project; pnpm with
  `enableGlobalVirtualStore=true` fails the same way. First seen as
  Metro `Unable to resolve "expo/virtual/env"` in an Expo 56 app after
  Babel injected that import. aubeshim's hoisted linker injection is not
  required to reproduce this. Before aube `1.41.0`, `metro`, `expo`, and
  `react-native` were not on the default
  `disableGlobalVirtualStoreForPackages` list.
  Docs: https://aube.jdx.dev/package-manager/global-virtual-store,
  https://aube.jdx.dev/package-manager/node-modules,
  https://aube.jdx.dev/troubleshooting,
  https://metrobundler.dev/docs/configuration/#watchfolders
  Related: [#32 next-gvs-auto-disable](https://github.com/jdx/aube/pull/32) /
  [#101 gvs-auto-disable-list](https://github.com/jdx/aube/pull/101) added the
  GVS auto-disable list;
  [#117 trim-gvs-auto-disable-list](https://github.com/jdx/aube/pull/117)
  dropped names that lacked a concrete repro;
  [#754 config-symlink-resolution](https://github.com/jdx/aube/discussions/754)
  is isolated config-loader resolution, not Metro's file map.
  Aube `1.41.0` adds `metro`, `expo`, and `react-native` to the default
  `disableGlobalVirtualStoreForPackages` list. A default isolated install
  now warns, materializes packages inside the project, and passes the Metro
  graph build. Explicit `--enable-global-virtual-store` still overrides the
  compatibility detection and reproduces the upstream Metro limitation by
  design.
  Upstream discussion: https://github.com/jdx/aube/discussions/1294
  Upstream fix: https://github.com/jdx/aube/pull/1297

- [`hoisted-react-peer-duplication`](hoisted-react-peer-duplication)
  (observed with aube `1.40.0`, fixed in aube `1.41.0`, retested on
  `1.41.0`): in a two-importer workspace, the
  alphabetically earlier package pins `react@19.2.3` and the later one pins
  `react@19.2.6` plus `zustand@5.0.11` (`peer react: ">=18.0.0"`, optional).
  Isolated aube shares one `react@19.2.6` realpath between web and zustand.
  `aube install --node-linker=hoisted` used to let mobile claim the
  workspace-root `react` slot with `19.2.3`, then materialize `19.2.6` twice
  (`packages/web/node_modules/react` and
  `node_modules/zustand/node_modules/react`). Node loads two module
  identities of the same version. Native pnpm `11.21.0` and `10.24.0`
  hoisted place `19.2.6` once at the workspace root and nest only
  `19.2.3` under mobile. Aube `1.41.0` now ranks conflicting hoisted versions
  across the workspace and places the more widely used `19.2.6` at the root,
  so web and zustand share one React identity. Distinct from
  [`hoisted-workspace-shared-dep-realpath`](hoisted-workspace-shared-dep-realpath)
  (same version across importers, fixed in aube `1.38.1`) and from
  [`hoisted-workspace-auto-install-freshness`](hoisted-workspace-auto-install-freshness)
  (warm-path slot check).
  Docs: https://aube.jdx.dev/package-manager/node-modules,
  https://aube.jdx.dev/package-manager/workspaces
  Related:
  [#1242 hoisted-shared-realpath](https://github.com/jdx/aube/discussions/1242) /
  [#1243 workspace-hoisted-planner](https://github.com/jdx/aube/pull/1243)
  shared one physical
  package for compatible hoisted deps; this leftover is the
  conflict-nest path for the same version.
  Upstream discussion: https://github.com/jdx/aube/discussions/1293
  Upstream fix: https://github.com/jdx/aube/pull/1296

- [`hoisted-workspace-auto-install-freshness`](hoisted-workspace-auto-install-freshness)
  (observed with aube `1.40.0`, fixed in aube `1.41.0`, retested on
  `1.41.0`): after a valid hoisted workspace install, a
  member-only direct dependency lives at the workspace-root
  `node_modules/<dep>` and the package-local
  `packages/<pkg>/node_modules/<dep>` slot is intentionally absent. Node
  resolves the dependency through the root placement. `aube run` and
  `aube exec` used to report `installed entry missing` for that absent slot
  and reinstall on every invocation. Aube `1.41.0` records the actual
  ancestor-visible placement, so repeated commands remain warm.
  `AUBE_NO_AUTO_INSTALL=1` and
  `--no-install` skip the check. Direct `aube run ok` reproduces without
  aubeshim when the workspace or env keeps `node-linker=hoisted`; without
  that, the first auto-install rewrites the tree to isolated and the
  second run stays warm. Distinct from
  [`hoisted-workspace-shared-dep-realpath`](hoisted-workspace-shared-dep-realpath)
  (shared package-root identity, fixed in aube `1.38.1`). Native pnpm
  `11.21.0` uses the same root-only hoisted placement.
  Docs: https://aube.jdx.dev/package-manager/install,
  https://aube.jdx.dev/package-manager/node-modules,
  https://aube.jdx.dev/package-manager/workspaces,
  https://aube.jdx.dev/settings/#setting-aubenoautoinstall
  Related:
  [#1242 hoisted-shared-realpath](https://github.com/jdx/aube/discussions/1242) /
  [#1243 workspace-hoisted-planner](https://github.com/jdx/aube/pull/1243)
  made the package-local slot intentionally absent;
  [#188 install-entry-freshness](https://github.com/jdx/aube/pull/188) added
  the warm-path
  `direct_entries` existence check.
  Upstream discussion: https://github.com/jdx/aube/discussions/1292
  Upstream fix: https://github.com/jdx/aube/pull/1295

- [`npm-lock-add-reresolve`](npm-lock-add-reresolve) (observed with aube
  `1.38.1`, fixed in aube `1.41.0`, retested on `1.41.0`): `aube install`
  treats a fresh npm `package-lock.json` as up to date, but `aube add` of a
  named spec used to re-resolve unrelated hoisted
  versions. The fixture pins `jest-config@29.7.0` exactly. The lockfile was
  produced by npm `11.17.0` with `npm install --ignore-scripts
  --package-lock-only --no-audit --no-fund`; npm `12.0.2` left that lock
  byte-identical. npm hoists `camelcase@5.3.1` and nests `camelcase@6.3.0`
  under `jest-validate`. Real `npm install is-number@7.0.0` only promotes
  that already-transitive package. `aube add is-number@7.0.0` hoists
  `camelcase` to `6.3.0`. The same rewrite happens for
  `aube add jest-config@29.7.0` (already the exact pin) and
  `aube install --fix-lockfile`, with either isolated or hoisted
  `AUBE_NODE_LINKER`. Aube `1.41.0` preserves reachable top-level npm
  placements when rewriting the lockfile, so the unrelated camelcase choice
  stays unchanged. Smaller trees (`express`, `esbuild`, a two-package
  `camelcase` pair) did not reproduce the hoist.
  Docs: https://aube.jdx.dev/package-manager/install,
  https://aube.jdx.dev/package-manager/lockfiles,
  https://aube.jdx.dev/package-manager/dependencies
  Related:
  [#1155 lock-diff-scope](https://github.com/jdx/aube/discussions/1155)
  expected an `add` lock diff to contain only the new package;
  [#938 optional-native-recording](https://github.com/jdx/aube/discussions/938)
  is optional-native
  recording, not unrelated version hoists;
  [`npm-lock-missing-entry`](npm-lock-missing-entry) is a different
  `--fix-lockfile` missing-path case.
  Upstream discussion: https://github.com/jdx/aube/discussions/1286
  Upstream fix: https://github.com/jdx/aube/pull/1287

- [`hoisted-workspace-shared-dep-realpath`](hoisted-workspace-shared-dep-realpath)
  (observed with aube `1.37.0`, fixed in aube `1.38.1`, retested on `1.38.1`):
  in a two-package workspace that pins the same version of a dependency in both
  packages, `aube install --node-linker=hoisted` used to materialize distinct
  real directories at each package's `node_modules/<dep>`, so Node and bundlers
  loaded multiple module instances. The linker now plans one workspace-wide
  hoisted tree; with default `hoistingLimits=none`, compatible deps hoist to a
  single workspace-root placement. Package-local `node_modules/<dep>` slots may
  be absent; the repro asserts identity with
  `require.resolve(..., { paths })` from each importer. First seen on a large
  Expo/Metro monorepo that forced hoisted for in-tree resolve and ended up with
  many physical `effect` trees under workspace packages.
  Docs: https://aube.jdx.dev/package-manager/node-modules,
  https://aube.jdx.dev/package-manager/workspaces
  Upstream discussion: https://github.com/jdx/aube/discussions/1242
  Upstream fix: https://github.com/jdx/aube/pull/1243

- [`pnpm-patch-edit-stale-lock-hash`](pnpm-patch-edit-stale-lock-hash)
  (observed with aube `1.36.0`, fixed in aube `1.37.0`, retested on `1.37.0`):
  after a declared patch file's content changed, frozen installs used to accept
  the stale lockfile silently while a plain install applied the new patch but
  retained the old content hash. Frozen installs now reject the drift with
  `ERR_AUBE_LOCKFILE_CONFIG_MISMATCH`, and a plain install applies the revised
  patch and refreshes the lockfile hash.
  Upstream discussion: https://github.com/jdx/aube/discussions/1197
  Upstream fix: https://github.com/jdx/aube/pull/1196

- [`pnpm-patch-commit-existing-patch`](pnpm-patch-commit-existing-patch)
  (observed with aube `1.36.0`, fixed in aube `1.37.0`, retested on `1.37.0`):
  `aube patch-commit` for an already-patched package used to replace the
  declared patch with an incremental-only diff that could not apply to pristine
  package contents. It now reuses the existing patch path and composes the old
  patch with the new edits, producing a patch that survives a clean reinstall.
  Upstream discussion: https://github.com/jdx/aube/discussions/1195
  Upstream fix: https://github.com/jdx/aube/pull/1196

- [`pnpm-user-npmrc-allowbuilds-read-only`](pnpm-user-npmrc-allowbuilds-read-only)
  (observed with aube `1.32.0` and `1.34.0`, fixed in aube `1.35.0`, retested
  on `1.36.0`): `aube config get allowBuilds` used to report a value from the
  user-level `~/.npmrc` that `aube install` then ignored, so the documented way
  to check the setting confirmed a configuration that had no effect. The same
  allowlist in `package.json#aube.allowBuilds` was always honored. Install only
  trusts project-scoped `allowBuilds` by design; the fix filters `.npmrc` rows
  from config inspection for settings that do not declare that source, so
  `config get` now returns `undefined` for a user `.npmrc` allowlist.
  Follow-up to the write half raised in
  [#617 global-allow-build](https://github.com/jdx/aube/discussions/617).
  Upstream discussion: https://github.com/jdx/aube/discussions/1158
  Upstream fix: https://github.com/jdx/aube/pull/1159

- [`pnpm-filter-add-prunes-platform-optionals`](pnpm-filter-add-prunes-platform-optionals)
  (observed with aube `1.32.0` and `1.34.0`, fixed in aube `1.35.0`, retested
  on `1.36.0`): in a workspace whose `supportedArchitectures` lists include
  `current`, `aube --filter <pkg> add` used to drop every foreign-platform
  optional dependency from a pnpm lockfile (45 esbuild platform entries to 0 on
  `1.34.0`). Portable lockfiles now keep every platform variant while
  fetch/link still honor `supportedArchitectures`. The repro passes
  `--allow-low-downloads` so aube's post-1.35 similar-name gate on `is-odd`
  does not block the add under test.
  Related to
  [#938 optional-native-recording](https://github.com/jdx/aube/discussions/938) /
  [#942 npm-lock-cross-platform-optionals](https://github.com/jdx/aube/pull/942)
  for the npm lockfile path.
  Upstream discussion: https://github.com/jdx/aube/discussions/1155
  Upstream fix: https://github.com/jdx/aube/pull/1156

- [`pnpm-file-dep-stale-store`](pnpm-file-dep-stale-store) (observed with
  aube `1.26.0`, fixed in aube `1.28.0`): a settled workspace with a nested
  `file:./modules/...` dependency kept serving a stale store copy under
  `node_modules/.aube/<name>@file+<path-hash>/` after the source directory
  changed on disk. Native pnpm re-added and refreshed the installed content
  from the same state. Aube now fingerprints local directory dependency
  contents before taking the warm "Already up to date" path.
  Docs: https://aube.jdx.dev/package-manager/dependencies,
  https://aube.jdx.dev/pnpm-users
  Upstream discussion: https://github.com/jdx/aube/discussions/1030
  Upstream fix: https://github.com/jdx/aube/pull/1034
- [`pnpm-patch-reresolve-drop`](pnpm-patch-reresolve-drop) (observed with
  aube `1.26.0`, fixed in aube `1.28.0`): a non-frozen `aube install` that
  re-resolved because of unrelated manifest drift lost pnpm-compatible patch
  metadata for a still-declared patch. Later aube builds restored the top-level
  entry but still dropped `(patch_hash=...)` identities, so a subsequent native
  pnpm `--frozen-lockfile` install failed. Aube now preserves or derives pnpm
  patch hashes on re-resolve.
  Docs: https://aube.jdx.dev/package-manager/lockfiles,
  https://aube.jdx.dev/pnpm-users
  Upstream discussion: https://github.com/jdx/aube/discussions/1029
  Upstream fix: https://github.com/jdx/aube/pull/1035
- [`pnpm-patch-stale-lock-path`](pnpm-patch-stale-lock-path) (observed with
  aube `1.26.0`, also reproduced on `1.25.2`, fixed in aube `1.27.0`): a
  non-frozen `aube install` failed reading a stale `patchedDependencies` path
  from the committed lockfile after the workspace moved to a different patch
  key and deleted the old patch file. Native pnpm re-resolved and applied the
  current patch from the same state. Fresh re-resolutions now replace the
  overlaid patch map with the current workspace declarations.
  Docs: https://aube.jdx.dev/package-manager/lockfiles,
  https://aube.jdx.dev/pnpm-users
  Upstream discussion: https://github.com/jdx/aube/discussions/1019
  Upstream fix: https://github.com/jdx/aube/pull/1022
- [`pnpm-patch-plain-unified-diff`](pnpm-patch-plain-unified-diff) (observed
  with aube `1.26.0`, also reproduced on `1.25.2`, fixed in aube `1.27.0`):
  aube's patch applier only recognized file sections introduced by a
  `diff --git` header line. Plain unified diffs starting with `---` / `+++`
  failed with `patch section missing file path`. Native pnpm applied the same
  patch from the same `patchedDependencies` entry. Aube now accepts plain
  unified diffs as well.
  Docs: https://aube.jdx.dev/cli/patch-commit,
  https://aube.jdx.dev/pnpm-users
  Upstream discussion: https://github.com/jdx/aube/discussions/1018
  Upstream fix: https://github.com/jdx/aube/pull/1021
- [`pnpm-bin-workspace-flag`](pnpm-bin-workspace-flag) (observed with aube
  `1.23.0`, fixed in aube `1.26.0`): pnpm's `bin -w` prints the workspace-root
  `node_modules/.bin` from a workspace package. Aube already supported the
  long `--workspace-root` global flag, and now accepts `-w`,
  `--workspace-root`, and `--workspace` directly on `aube bin`. The repro
  confirms `aube bin -w` matches native pnpm's output from a workspace package.
  Docs: https://aube.jdx.dev/cli/bin.html,
  https://aube.jdx.dev/pnpm-users.html
  Upstream discussion: https://github.com/jdx/aube/discussions/988
  Upstream fix: https://github.com/jdx/aube/pull/993
- [`global-outdated-packages`](global-outdated-packages) (observed with aube
  `1.21.0`, fixed in aube `1.23.0`): aube supports global package installs and
  global updates, but `aube outdated -g` was rejected with an unexpected
  argument error instead of checking globally installed packages. The repro
  installs `is-positive@1.0.0` into an isolated aube global directory, confirms
  the package is globally listed, and then shows `aube outdated -g` reports the
  stale global version. aube returns exit code `1` when outdated globals exist,
  matching npm-style outdated semantics.
  Docs: https://aube.jdx.dev/package-manager/dependencies.html,
  https://aube.jdx.dev/cli/outdated
  Upstream fix: https://github.com/jdx/aube/pull/910
- [`dlx-allow-build-flag`](dlx-allow-build-flag) (observed with aube `1.18.0`,
  fixed in aube `1.18.2`): `aube dlx --allow-build=esbuild vite --version`
  treated `--allow-build=esbuild` as the package to execute and failed with an
  invalid package-name registry error. pnpm `11.3.0` accepts the same `dlx`
  flag, and pnpm documents `pnx`, `pnpm dlx`, and `pnpx` as aliases that
  support `--allow-build` for allowing named packages to run postinstall scripts
  during the temporary install.
  Docs: https://pnpm.io/cli/pnx,
  https://aube.jdx.dev/package-manager/lifecycle-scripts,
  https://aube.jdx.dev/cli/add
- [`bun-patched-dependencies`](bun-patched-dependencies) (observed with aube
  `1.14.1`, fixed in aube `1.15.0`): aube installs from Bun's text `bun.lock`,
  but it does not apply Bun's top-level `patchedDependencies` manifest field.
  Native Bun applies the patch from the same manifest and lockfile. Aube
  documents patch support through `aube.patchedDependencies` /
  `pnpm.patchedDependencies`, but the Bun rollout docs do not mention Bun's
  top-level field.
  Docs: https://aube.jdx.dev/package-manager/configuration,
  https://aube.jdx.dev/bun-users
  Upstream discussion: https://github.com/jdx/aube/discussions/722
- [`bun-workspace-link`](bun-workspace-link) (observed with aube `1.13.1`,
  fixed in aube `1.14.1`): aube installs from Bun's text `bun.lock`, but a
  workspace dependency symlink inside `packages/app` points to the workspace
  root instead of `packages/contracts`.
  Upstream discussion: https://github.com/jdx/aube/discussions/691
- [`npm-lock-missing-entry`](npm-lock-missing-entry) (observed with aube
  `1.14.0`, fixed in aube `1.14.1`): aube repairs a stale npm
  `package-lock.json` by adding the root `expo-router` dependency spec,
  but it does not add `packages["node_modules/expo-router"]`. A clean frozen
  aube install then omits `node_modules/expo-router`. The stale npm lock was
  produced by npm `11.14.1` from the same manifest before `expo-router` was
  added, using `npm install --package-lock-only --ignore-scripts --no-audit
  --no-fund`.
  Upstream discussion: https://github.com/jdx/aube/discussions/690
- [`yarn-hoisted-transitive-dependency`](yarn-hoisted-transitive-dependency)
  (observed with aube `1.14.1`, fixed in aube `1.15.0`): aube hoisted mode
  installs from a Yarn v1 `yarn.lock`, but the materialized dependency tree
  does not make `magic-string`'s declared dependency `sourcemap-codec`
  resolvable from `magic-string`. Native Yarn v1.22.22 installs the same
  lockfile with that dependency resolvable. This was first seen through a
  `react-scripts@5.0.0` hoisted-mode failure on `react-dev-utils/crossSpawn`,
  but reduces to this smaller transitive dependency case. The repro disables
  aube's global virtual store so unrelated cached installs cannot mask the
  missing dependency.
  Docs: https://aube.jdx.dev/package-manager/node-modules,
  https://aube.jdx.dev/package-manager/lockfiles,
  https://aube.jdx.dev/troubleshooting
  Upstream discussion: https://github.com/jdx/aube/discussions/725
- [`yarn-scoped-dependency-linking`](yarn-scoped-dependency-linking) (observed
  with aube `1.14.1`, fixed in aube `1.15.0`): aube installs from a Yarn v1
  `yarn.lock`, but the materialized dependency tree does not make
  `@rollup/plugin-replace`'s declared dependency `@rollup/pluginutils`
  resolvable from `@rollup/plugin-replace`. Native Yarn v1.22.22 installs the
  same lockfile with that dependency resolvable. This was first seen through a
  `react-scripts@5.0.0` build failure involving `workbox-build`, but reduces
  to this smaller scoped-dependency case. The repro disables aube's global
  virtual store so unrelated cached installs cannot mask the missing scoped
  dependency.
  Docs: https://aube.jdx.dev/package-manager/node-modules,
  https://aube.jdx.dev/package-manager/lockfiles,
  https://aube.jdx.dev/troubleshooting
  Upstream discussion: https://github.com/jdx/aube/discussions/723

## Mitigated

- [`package-config-symlink-resolution`](package-config-symlink-resolution)
  (observed with aube `1.15.0`, still present with aube `2.8.2` in default
  isolated mode): aube installs a package whose config file requires one of that
  package's declared dependencies, but loading that config through the package's
  top-level `node_modules/<pkg>` symlink cannot resolve the declared dependency.
  Loading the same file through `fs.realpathSync` succeeds because Node's
  resolver then starts inside the aube virtual-store package directory. This was
  first seen through Expo / React Native autolinking, where `expo`'s
  `react-native.config.js` requires `expo-modules-autolinking/exports`; if that
  config load fails, autolinking falls back to parsing native sources and
  generates an invalid `expo.core.ExpoModulesPackage` import. The reduced repro
  also fails with pnpm `11.1.3`, so this is an isolated symlink layout
  compatibility edge rather than an aube-only divergence from pnpm.
  Mitigated by `aube install --node-linker=hoisted`, and by aubeshim
  for npm-shaped local commands, which runs npm-shimmed aube invocations with
  `AUBE_NODE_LINKER=hoisted` unless the caller already selected a node linker.
  Upstream discussion: https://github.com/jdx/aube/discussions/754
- [`install-omit-optional`](install-omit-optional) (observed with aube
  `1.14.1`, still present with aube `1.37.0`): aube rejects
  `aube install --omit optional` with an unexpected argument error. This blocks
  npm/Bun-compatible production install commands that use `--omit optional`;
  aube's documented equivalent is `--no-optional`. Mitigated in aubeshim,
  which translates npm/Bun `--omit optional` to aube `--no-optional`
  and npm/Bun `--omit dev` to aube `--prod`.
  Docs: https://aube.jdx.dev/package-manager/install

Each case has a `repro.sh` script that exits zero when aube behaves correctly
and non-zero when the issue is observed.

# Rancher UI Plugin Charts

This repository contains Helm charts for official UI Plugins (Extensions) from Rancher

## Requirements

* Charts must be Helm 3 compatible.

* Chart must be **published** in a **public Github** repository that we can reference.

* Every version must be **Prime-only**. See [Prime-only extensions](#prime-only-extensions).

## Workflow

### 1. Fork the [UI Plugin Charts](https://github.com/rancher/ui-plugin-charts) repository, clone your fork, checkout the **main** branch and pull the latest changes. 
Then create a new branch off of main

### 2. Update the `manifest.json` with your Extension metadata.

```json
{
  "extensions": {
    "kubewarden": {
      "repo": "rancher/kubewarden-ui",
      "branch": "gh-pages",
      "versions": [
        "1.0.0",
        "1.1.0",
        "1.2.0
      ]
    }
  }
}
```

### 3. If this is a **new extension**, add `patches/<ext>/patches.json`

Everything published from this repository must be Prime-only. Unless the upstream `Chart.yaml` already sets
`catalog.cattle.io/prime-only: "true"`, add the annotation through the patch mechanism in the same PR:

```json
{
  "patches": [
    {
      "versions": ">= 0.0.0",
      "annotations": {
        "catalog.cattle.io/prime-only": "true"
      }
    }
  ]
}
```

Nothing in CI enforces this, so it is on the submitter and the reviewer to confirm it. See
[Prime-only extensions](#prime-only-extensions) for the detail.

### 4. Commit your changes
```bash
git add manifest.json patches/
git commit -m "Submitting rancher/kubewarden-ui version 1.2.0"
```

### 5. Push your commit
```bash
git push origin <your_branch>
```

### 6. Open a pull request on the **main** branch

Once your pull request is approved and merged, an automated workflow will sync this repository with the build assets from the supplied repository within the `manifest.json` file and generate a PR with all the new files to update the Helm Chart, which will need review and approval

### 7. Merging PR that updates Helm Chart

Once the PR that updates Helm Chart is approved and merged, the Helm Chart in the `main` branch should be automatically updated. After this, a new automated workflow will run that 
will release the extensions catalog (airgapped) and also create a release tag in the repository.

## Configuration File

Required properties for `manifest.json`
| Property | Type | Description |
| --------- | :---: | ------------- |
| `[extension key]` | `Object` | This object is representative of the Extension **package** name. For example, the [clock](https://github.com/rancher/ui-plugin-examples/tree/main/pkg/clock) package within the [`ui-plugin-examples`](https://github.com/rancher/ui-plugin-examples/tree/main) repository, `clock` would be the extension key.
| `repo` | `String` | Defines the upstream **Github** repository to pull the build assets from.
| `branch` | `String` | Defines which branch to pull from the upstream `repo`
| `versions` | `String[]` | An array of version strings which correspond to the Extension **package** version(s) to be synced with this repository. For example, the [clock](https://github.com/rancher/ui-plugin-examples/tree/main/charts/clock) extension package has two versions, `0.1.0` and `0.2.0` would be added.

Optional properties

| Property | Type | Description |
| --------- | :---: | ------------- |
| `bundle` | `Boolean` | Set to `true` when the chart being synced is a **bundle** — an umbrella chart with several extensions vendored inside it. Defaults to `false`. The scripts detect a bundle from the chart itself if you leave it out, but set it anyway: the dry run's fixture rule reads the manifest, not charts. See [Bundled extensions](#bundled-extensions).

### Examples

```json
{
  "extensions": {
    "elemental": {
      "repo": "rancher/elemental-ui",
      "branch": "main",
      "versions": [
        "1.2.0",
        "1.1.0",
        "1.0.0"
      ]
    },
    "kubewarden": {
      "repo": "kubewarden/ui",
      "branch": "gh-pages",
      "versions": [
        "1.0.0",
        "1.0.1",
        "1.0.2",
        "1.0.3",
        "1.0.4",
        "1.0.5",
        "1.0.6",
        "1.1.0",
        "1.2.0"
      ]
    }
  }
}
```

## Bundled extensions

A **bundle** is a Helm umbrella chart with several extensions vendored inside it — one card, one version,
one install, instead of three of each.

> **Nothing is bundled here yet.** No entry in `manifest.json` sets `bundle: true`, and no repository this
> one syncs from currently publishes a bundle chart — `rancher/security-ui-exts`, which built one while the
> feature was being developed, publishes only its members today. The examples below use `security-ui-exts`
> with `vulnerability-scanner` and `runtime-enforcer` because that is the shape the tooling was written and
> tested against; take them as illustrations, not as something you can sync as written. The offline
> fixtures in `scripts/test-verify-sync-output` and `scripts/test-detect-bundle` are the real coverage
> until a bundle is listed.

Nothing about a bundle is decided here. It is declared in the **extension repository's** root `package.json`,
under `rancher.bundles[]`, and released with a `bundle-<name>-<version>` tag — see
[Bundling extensions](https://extensions.rancher.io/extensions/next/advanced/bundling-extensions). This
repository only has to recognise one when it syncs it.

> Do not confuse `rancher.bundles[]` with the `bundle` field below. The first declares and builds a bundle,
> in the extension's own repository. The second is this repository's local marker saying "the chart I am about
> to sync is one".

### Listing a bundle in the manifest

Same as any other entry, plus `bundle: true`. The key is the **bundle's** chart name, and `versions` are the
bundle's own versions — not its members':

```json
{
  "extensions": {
    "security-ui-exts": {
      "repo": "rancher/security-ui-exts",
      "branch": "gh-pages",
      "bundle": true,
      "versions": ["1.0.1"]
    }
  }
}
```

A member can also be listed in its own right, from the same repository, and the two never collide — the
catalog image keeps a bundle's copy of a member nested inside the bundle's own directory rather than sharing
`plugin/<member>-<version>` with the standalone release.

### How a bundle is laid out

What a repository that publishes a bundle lays out on its `gh-pages` branch, and therefore what gets
synced — the umbrella chart sits beside the member charts rather than replacing them, so a repository can
publish both:

```
charts/security-ui-exts/1.0.1/                      <- umbrella: no templates/ of its own
charts/security-ui-exts/1.0.1/charts/runtime-enforcer/        <- member chart, has templates/cr.yaml
charts/security-ui-exts/1.0.1/charts/vulnerability-scanner/
extensions/security-ui-exts/1.0.1/runtime-enforcer/0.1.1/     <- member JS
extensions/security-ui-exts/1.0.1/runtime-enforcer/0.1.1.tgz
```

The umbrella carries the card — name, description, icon, README, annotations — and renders nothing. Each
vendored member carries its own `values.yaml` with its own `plugin.endpoint` and `plugin.compressedEndpoint`,
and renders **one `UIPlugin` per member**, named after the member, at the member's own version:

```
$ helm template security-ui-exts charts/security-ui-exts/1.0.1
  name: runtime-enforcer           version: 0.1.1
  name: vulnerability-scanner      version: 0.9.2
```

### What the scripts do differently

| Script | For a bundle |
| --- | --- |
| `sync-charts` | rebuilds each member's endpoints from the member's own identity and fails if the assets are missing, instead of rewriting the single `templates/cr.yaml`. Skips the `plugin/package.json` icon rewrite — a bundle has none at that level |
| `sync-checks` | skips the `plugin/package.json` description and version checks for the same reason; `Chart.yaml`, README and icon are still checked |
| `bundle-catalog` | gives the bundle its own `img/` directory, blanks each member's `compressedEndpoint`, and nests members under `<bundle>-<version>/<member>-<member-version>` |
| `patch-extensions` | no bundle handling. It patches the umbrella's `Chart.yaml` and never reaches members — see the caveat below |
| `detect-bundle.sh` | sourced by the first three; decides per version whether the chart is a bundle, so none of them has to take the manifest's word for it |

> **`patch-extensions` and `prime-only` on a bundle.** There are two gates, and for a single extension
> `patch-extensions` writes the annotation into both: `Chart.yaml`, which `isSupportedChartVersion` reads to
> decide whether the version can be installed at all, and `values.yaml`'s `plugin.metadata`, which the chart
> renders into the `UIPlugin` and which `shouldNotLoadPlugin` reads at load time. For a bundle it only reaches the
> umbrella — and the umbrella renders no `UIPlugin`. Each member renders its own, from its own vendored
> `values.yaml`, which nothing here patches.
>
> So a member that publishes `prime-only` in its own metadata keeps it inside a bundle; both members of
> `security-ui-exts` do, and their `UIPlugin`s carry it. The one that loses it is a member that does not
> publish it and would have relied on being patched here: its `UIPlugin` carries no `prime-only` and
> `shouldNotLoadPlugin` has nothing to act on. Installation is still gated on the patched umbrella, so this is a
> missing second line of defence rather than an open door, but it cannot be fixed from this repository.
> When a bundle of Prime-only extensions is first listed, check each **member's** own metadata carries the
> annotation and raise it upstream if not.

### Forgetting the flag is survivable, but still set it

`bundle: true` is a human restating something the chart already declares, so the scripts no longer depend on
it. `scripts/detect-bundle.sh` settles it per version, from the chart, and warns:

```
 ! security-ui-exts 1.0.1 is a bundle, but manifest.json does not say so - detected from the chart
   Add "bundle": true to its manifest entry; the dry run's fixtures rely on it.
```

One signal: **`catalog.cattle.io/ui-extensions-bundle-members` in `Chart.yaml`**. `build-extensions-bundle`
has written it unconditionally for every bundle since the first version of that script, so no bundle exists
without it, and the Extensions screen reads the same annotation to spot an install conflict before anything is
installed. The umbrella *shape* — no `templates/` of its own, members under `charts/` — is what a bundle
structurally is, but inferring from it would mean two definitions to keep in step when the annotation already
settles it, so it is deliberately not a second signal.

Detection only ever turns the flag **on**. An entry that says `bundle: true` behaves exactly as before, so a
chart can never be read as something other than what the manifest declared.

Why detect rather than just trust the manifest: forgetting the flag does not corrupt anything — it stops the
run, in both scripts. `sync-charts` is under `set -e` throughout; `bundle-catalog` is not, but its first icon
download turns `set -e` on and it stays on, and the single-extension path checks its own failures with
`|| exit 1` so the first extension it processes is covered too. What detection buys is the message. Without it
the whole explanation was `sed: .../templates/cr.yaml: No such file or directory`, which says nothing about
the manifest entry that caused it.

`scripts/test-detect-bundle` tests the two detection functions in isolation, and that is the whole of the
coverage. **Nothing in CI exercises what the scripts do with the answer.** `manifest.json` lists no bundle,
so every chart CI sees is a single extension: `sync-mechanism-dry-run.yml` runs `sync-charts` and
`catalog-build-dry-run.yml` runs `bundle-catalog`, and both take the not-a-bundle branch every time — take
detection out of either and CI stays green today. The bundle *shape* is covered offline, by the fixtures in
`scripts/test-verify-sync-output`. Once a bundle is listed the dry run's fixture rule picks it up and the
real paths start running, with nothing else to change.

**Still set the flag.** It is self-documenting in the manifest, and the dry run's fixture rule
(`scope-manifest --fixtures`) selects a bundle by `bundle == true` — it reads the manifest, not charts, so an
undeclared bundle will not be picked as the CI fixture.

### A bundle needs Rancher 2.17

`build-extensions-bundle` raises the floor of `catalog.cattle.io/rancher-version` to `>= v2.17.0-0`
automatically (`MIN_RANCHER_VERSION`), and fails the build when a range cannot be raised. Only the bundle's own annotations gate installability — members' are ignored when installed via the
bundle — so the bundle's range should be the intersection of its members'.

### Trying one locally

Point it at a `gh-pages` branch that really does publish an umbrella chart under
`charts/<bundle>/<version>` — as above, none of the repositories in `manifest.json` does today, so this needs
a branch you have built yourself with `build-extensions-bundle`:

```bash
mkdir -p /tmp/bundle && cd /tmp/bundle && cp -R <repo>/scripts .
cat > manifest.json <<'EOF'
{"extensions":{"<bundle>":{"repo":"<org>/<repo>","branch":"gh-pages",
  "bundle":true,"versions":["<version>"]}}}
EOF
./scripts/sync-charts && ./scripts/verify-sync-output --expect manifest.json .
```

Leave `bundle: true` out to see the detection path instead: it warns, carries on, and produces the same tree.

## Prime-only extensions

Everything published from this repository is a **Rancher Prime** extension. Every chart version carries:

```yaml
annotations:
  catalog.cattle.io/prime-only: "true"
```

Dashboard reads it per chart version (`isSupportedChartVersion` in `shell/config/uiplugins.js`): on a community
Rancher the version is shown as incompatible and cannot be installed, and an already installed one stops
loading. On a Rancher Prime install nothing changes beyond a "Prime" label on the card.

Because the check is **per version**, a single version without the annotation is enough to leave the extension
installable on community Rancher, which is why the policy covers every published version rather than just the
recent ones.

### How it is applied

Through the patch mechanism, with one entry per extension in `patches/<ext>/patches.json`:

```json
{
  "versions": ">= 0.0.0",
  "annotations": {
    "catalog.cattle.io/prime-only": "true"
  }
}
```

`>= 0.0.0` matches every version, including versions published in the future, so no one has to remember to
re-apply it. The entry deliberately has no `dir`, which keeps it from dragging README and icon patches onto
old versions along with the annotation.

An upstream repository is free to set the annotation in its own `Chart.yaml` instead - the patch entry then
finds the value already correct and leaves the chart alone.

### Adding a new extension

A version ends up Prime-only when either:

* the incoming `Chart.yaml` already has `catalog.cattle.io/prime-only: "true"`, or
* `patches/<ext>/patches.json` has an entry whose `versions` range covers the version being added and sets the
  annotation.

So when you add a **new extension** to `manifest.json`, create `patches/<ext>/patches.json` with the entry
above in the same PR, unless the upstream chart already sets it. This is **not** checked by CI, so it is on the
submitter and the reviewer to confirm it - a version covered by neither route is published without the
annotation and stays installable on a community Rancher.

## Which versions ship in the airgap catalog image

Everything listed in `manifest.json` is published to the GitHub Helm repo at
`rancher/ui-plugin-charts`, which is the repo connected Rancher installs use. Adding a version here is still a
plain append, and versions are not removed from the manifest as a matter of routine.

The **airgap catalog image** (`rancher/ui-plugin-catalog`) is different. Every version in it costs airgap
customers bandwidth and disk, and the image had grown past a gigabyte, so it ships a filtered subset:

> **For each major version, keep the last 3 minors, and for each of those keep only the latest patch.**

For example, Kubewarden publishes 63 versions; the image ships 10 of them — `1.4.3`, `1.5.0`, `1.6.10`,
`2.0.1`, `2.1.6`, `3.0.3`, `3.1.3`, `4.0.3`, `4.1.5`, `4.2.3`.

The filter is applied at build time by `scripts/bundle-catalog`, not by editing the manifest. That means the
policy is reversible — change the rule and the next image is different — and that no installed extension ever
loses the endpoint it loads from.

### What this means when you add a version

Nothing changes about how you add one: append it to `manifest.json` as before.

Be aware that the image contents are a sliding window, so **adding a version can push another one out of the
image**. Publishing Kubewarden `4.3.0` means major 4 has four minor lines, so `4.0.3` stops being bundled. The
version is still published to the Helm repo and still installable on connected clusters; it just stops being
available to new airgap installs.

You do not need to work this out by hand. CI posts the before/after image contents on every PR that touches
`manifest.json` (`.github/workflows/catalog-contents-report.yml`), so the effect is visible in review.

### Exceptions

Sometimes a version has to stay in the image even though the rule would drop it — almost always because it is
the only build compatible with a Rancher line we still support. Declare those under `versionPolicy.exceptions`,
with a reason:

```json
{
  "versionPolicy": {
    "minorsPerMajor": 3,
    "exceptions": {
      "harvester": [
        { "version": "1.0.6", "reason": "Newest Harvester build compatible with Rancher 2.10 (requires >= 2.10.1)" }
      ]
    }
  },
  "extensions": { "...": {} }
}
```

Harvester is the live example: it has only ever shipped major 1, so the rule alone would leave Rancher 2.10,
2.11 and 2.12 with no compatible build in the image at all.

Before adding an exception, check the `catalog.cattle.io/rancher-version` annotation in that version's
`Chart.yaml` — that is what decides whether dropping it leaves a supported Rancher release with nothing to
install. When a Rancher line goes EOL, the exceptions that existed only to serve it should be removed.

An exception can only ever re-add a version that is already in the manifest; it cannot introduce one we do not
publish.

### Working with the policy locally

```bash
# what the catalog image would contain
./scripts/catalog-versions

# just one extension, as bundle-catalog asks for it
./scripts/catalog-versions --ext kubewarden

# machine-readable
./scripts/catalog-versions --format json

# flag exceptions that no longer point at a published version
./scripts/catalog-versions --warn

# what a manifest change would do to the image
./scripts/catalog-report <base-manifest> [<head-manifest>]

# unit tests for the resolver
./scripts/test-catalog-versions
```

`scripts/catalog-versions` is the single source of truth for catalog contents. `scripts/bundle-catalog` calls it
to decide what to bundle and CI calls it to build the report, so the report cannot drift from what ships. Do not
reimplement the rule anywhere else.

### Removing a version deliberately

The policy is about what the image ships. If a version needs to be **withdrawn** — a bad release, a security
problem — remove it from `manifest.json` as normal. `scripts/sync-charts` still deletes its chart, extension and
asset directories on the next sync, and it disappears from both the Helm repo and the image.

Note that doing so breaks any connected cluster currently running that version: the installed `UIPlugin` CR
points at `raw.githubusercontent.com/rancher/ui-plugin-charts/main/extensions/<name>/<version>`, and Rancher
re-fetches from there whenever its plugin cache is rebuilt. That is the right behaviour for a withdrawal, and
the reason routine cleanup is not done this way.

### Checking the sync still works

`.github/workflows/sync-mechanism-dry-run.yml` runs the sync on **every PR that touches `manifest.json` or
anything in `scripts/`**, and then asserts what came out of it.

It cannot sync the whole manifest — `scripts/sync-charts` clones every repository listed, before the
per-version skip, and `harvester-ui-extension` alone is 5.3 GB. So it works out what the PR actually adds and
syncs only that, in a scratch workspace:

| What the PR does to `manifest.json` | What gets synced |
| --- | --- |
| adds a new extension key | all its versions |
| adds versions to an existing key | only the added versions |
| changes only `repo`/`branch`/`bundle` | the newest version |
| removes versions | nothing |
| doesn't touch it (a scripts-only PR) | fixtures, taken from the manifest itself |

Scoping is per **(extension, version)**, not per extension: `sync-charts` only skips a version when
`charts/<name>/<version>` already exists, and a scratch workspace has none — so scoping to the `kubewarden`
entry because it gained one version would sync all 64 of them.

**The assertion is the point of the job.** A sync can finish cleanly and still produce a chart that loads the
extension from the source repository instead of from here — that is what
[#309](https://github.com/rancher/ui-plugin-charts/pull/309) shipped, and it printed `repointed` and exited 0.
So `scripts/verify-sync-output` reads the charts **rendered**, as a cluster would, and requires every icon and
endpoint to be served from the tree the sync just built and to resolve to something in it. Checking the exit
code alone would wave that straight through.

Three things are asserted, and each closes a hole the others leave:

* **The chart directory** — every icon resolves to a non-empty file, every endpoint to a non-empty
  directory, and all of them under this repository's prefix.
* **The packaged chart** beside it under `assets/`, which is the artefact Rancher actually installs. It
  matches the directory today because both scripts package after patching; this is what keeps it that way.
* **With `--expect <manifest>`, that everything asked for arrived.** The loop can only judge what it finds,
  so a version that silently never reached the tree is invisible to it — every chart that *did* arrive is
  fine, and the job goes green over a sync that produced half of what it should have.

Everything it runs, runs locally too:

```bash
# work out what a PR adds (or fall back to fixtures)
./scripts/scope-manifest <base-manifest> <head-manifest>
./scripts/scope-manifest --fixtures <base-manifest> <head-manifest>

# assert a tree a sync produced
./scripts/verify-sync-output <root>
./scripts/verify-sync-output --expect <manifest> <root>

# unit tests — no network, a second or two
./scripts/test-scope-manifest
./scripts/test-verify-sync-output
./scripts/test-detect-bundle
```

To reproduce the whole job against one extension:

```bash
mkdir -p /tmp/dry && cd /tmp/dry && cp -R <repo>/scripts .
./scripts/scope-manifest --fixtures <repo>/manifest.json <repo>/manifest.json > manifest.json
./scripts/sync-charts && ./scripts/verify-sync-output --expect manifest.json .
```

One gap to know about: **CI does not exercise the bundle code paths**, because `manifest.json` has no
`bundle: true` entry yet, so the fixtures resolve to a single extension. The fixture rule picks a bundle up
automatically as soon as one is listed, and nothing else needs changing when that happens. Until then the
bundle assertions are covered by the synthetic fixtures in `scripts/test-verify-sync-output`, and by running
a real bundle through by hand — see [Bundled extensions](#bundled-extensions).

### Checking the catalog still builds

The catalog build takes about 4-5 minutes, so it runs as a dry run — building the image and stopping before the
push — on **every PR that touches `manifest.json`**, alongside the contents report. A PR therefore exercises
exactly what a release will do.

It then runs the same `scripts/verify-sync-output` against the tree the image was built from, with the
in-cluster service URL as the expected prefix, and reports the assembled size into the PR summary:

```bash
./scripts/catalog-versions --format json \
  | jq '{ extensions: (to_entries | map({ key: .key, value: { versions: .value } }) | from_entries) }' \
  > /tmp/expected-catalog.json

./scripts/verify-sync-output --charts tmp/_container --tree tmp/container \
  --expect /tmp/expected-catalog.json \
  --prefix http://ui-plugin-catalog-svc.cattle-ui-plugin-system:8080
```

The `--expect` list comes from `catalog-versions`, the same resolver the build used, so a version the build
was asked for and quietly failed to copy fails here instead of shipping as a gap. That matters more in this
script than in `sync-charts`: `bundle-catalog` is not under `set -e` until its first icon download, so a
failure in the first extension it processes carries on.

A catalog image can build perfectly and still be useless air-gapped, if what is in it points back out at
GitHub. `--dry-run` keeps its workspace for exactly this reason; a real release still cleans up.

The same job also runs **weekly on a schedule**, because `scripts/bundle-catalog` fetches its Dockerfile and
packaging scripts from `rancher/dashboard` master at build time, unpinned:

```bash
git checkout subdir/master -- shell/scripts/extension/helm
```

A change on dashboard master can break the catalog release with no commit in this repository at all, and no PR
trigger would ever catch it.

Both paths call the same reusable workflow (`.github/workflows/catalog-build-dry-run.yml`), so there is no
second copy of the build steps to drift. It can be run on demand from the Actions tab, or locally:

```bash
./scripts/bundle-catalog --tag dry-run --dry-run
```

The dry run needs no registry credentials, so it also works on pull requests from forks.

## How to patch an extension metadata

We now provide the ability to change metadata on published extensions in this repository. Let's cover the fundamentals on how this works.

### What metadata can be updated

- extension "card" `name`, which will be updated as `catalog.cattle.io/display-name` annotation in `Chart.yaml` and `values.yaml` (both `charts` folder and TGZ)
- extension "card" `description`, which will be updated as `description` field in `Chart.yaml` (both `charts` folder and TGZ)
- extension annotations, which will be updated in `Chart.yaml` and `values.yaml` (both `charts` folder and TGZ)
- extension `README` (present in slide-in panel when you click on extension card), which will be applied to `charts` folder  (and also same folder inside TGZ)
- extension ICON, which will be renamed, applied to `/icons` folder and path updated to point to the correct asset in in `Chart.yaml` (both `charts` folder and TGZ)


### How to apply these changes

- create a folder called `patches` in the root of this repo
- create a folder per extension. Ex: if you want to apply changes to Elemental, create a folder called `elemental` (folder name must match the same folder name as applied to other areas of this repo)
- inside that `elemental` folder create a file called `patches.json` which will contain the changes you want to apply for `name`, `description` and `annotations`, like:
```
{
  "patches": [
    {
      "versions": ">3.0.0 <4.0.0",
      "dir": "3.0.1",
      "name": "some-new-name-for-extension",
      "description": "some-new-description-for-extension",
      "annotations": {
        "a-demo-annotation111": "some-value-for-the-annotation111",
        "a-demo-annotation11122": "some-value-for-the-annotation11122"
      }
    }
  ]
}
```
- the `versions` semver check will only apply the changes to the interval (or simple condition) that you want to
- the `dir` folder is the name of the folder **inside** `elemental` folder, where file assets like `README` and `icon` will live, which will be applied as patch

### Caveats

- For the **ICON** change, the icon file must be called `icon` (it doesn't care about the file extension, since it can be a `svg` or `png`) in order for it to be considered as change
- For the **README** change: the file content must be different than the `README` originally present on the extension in order to be applied, otherwise it's ignored
- For the **ANNOTATIONS** change: if every annotation in the entry is already set to the value you are asking for, the entry is skipped. The chart is not unpacked and repacked, so its digest in `index.yaml` does not change for a patch that would not have changed anything
- A version can match **more than one entry** in the same `patches.json` - for example a `name`/`description` entry and an `annotations` entry. Each entry is evaluated on its own, so one entry never leaks its changes into the next


### How does the script work

- starts by going through `manifest.json` and list all of the extensions we have in the repo
- goes through the `patches` folder structure and cross-checks if there's a match with the given `manifest.json` it's going through
- if there's a folder match, it goes through `patches.json`, does a check on the versions condition present on the file and see if the version of given extension on the manifest we are looking at fits as patch candidate
- the `versions` range is evaluated by `scripts/version-range.sh`
- if it matches, then it starts by doing checks on whether to apply any of the above changes and creates "APPLY" flags for each different metadata change. The flags are reset for every entry in `patches.json`, so an entry that only sets annotations cannot inherit the name or description of the entry before it
- after all checks are done, it's time to apply them. Starts by unpacking the TGZ and changing all the metadata we've check before both outside the TGZ assets and inside them as well
- once all changes are done, repacks the TGZ, applies the same permissions as the original file and regens the `index.yaml`
- if none of the checks produced an "APPLY" flag there is nothing to write, so the TGZ is left untouched

## Running the patch-extensions script

The `patch-extensions` script can be run with optional arguments to override the default repository organization and branch:

```bash
# Default: uses rancher organization and main branch
./scripts/patch-extensions

# Custom organization and branch (useful for testing/previewing on forks)
./scripts/patch-extensions aalves08 15413-update-names-extensions-test

# Only override organization
./scripts/patch-extensions your-github-username
```

**Parameters:**
- `$1` (optional): GitHub organization name (default: `rancher`)
- `$2` (optional): Branch name (default: `main`)

## Patching as Part of the Sync Mechanism

The `patch-extensions` script is now automatically executed as part of the sync workflow. This means that whenever extensions are synced into the repository, any patches defined for those extensions are applied immediately.

### Automated Sync Workflow

1. When `manifest.json` is updated on the `main` branch, a GitHub Actions workflow triggers automatically
2. The workflow syncs extension assets from upstream repositories
3. The `patch-extensions` script runs automatically to apply any configured patches
4. All changes (synced assets + patches) are committed together in a single PR

This ensures that patches are always applied consistently and are never missed during the sync process.

## Preventing Duplicate Patching with `.patched.json`

To prevent the same extension@version from being patched multiple times across syncs, the system maintains a `.patched.json` file that tracks which extensions have already been patched.

### How `.patched.json` Works

When patches are applied, an entry is automatically added to `.patched.json` with a timestamp:

```json
{
  "observability@2.3.1": "2026-05-14T16:38:04Z",
  "stackvista@1.0.0": "2026-05-14T16:38:04Z",
  "kubewarden@4.1.1": "2026-05-14T12:00:00Z"
}
```

**Behavior:**
- **First sync**: Extensions matching patch conditions are patched and logged to `.patched.json`
- **Subsequent syncs**: Extensions already in `.patched.json` are skipped (not re-patched)
- The `.patched.json` file is committed as part of the workflow, ensuring all environments stay in sync

### Re-patching an Extension

If you need to re-patch an extension that was previously patched:

1. **Remove the entry** from `.patched.json`:
   ```bash
   # Edit .patched.json and remove the line:
   # "observability@2.3.1": "2026-05-14T16:38:04Z",
   ```

2. **Update your patch definition** in `patches/[extension]/patches.json` as needed

3. **Commit both changes** and push
   ```bash
   git add .patched.json patches/[extension]/patches.json
   git commit -m "Re-patch observability@2.3.1"
   git push
   ```

4. The next sync will re-apply the patches to that extension@version

This explicit removal approach ensures that re-patching is intentional and visible in git history.

### Is re-patching safe?

Yes. Every operation the script performs writes an absolute value rather than appending to what is already
there, so applying the same patch twice lands on the same result as applying it once:

- **name** and **description** are `yq` assignments, so they overwrite with the same string
- **annotations** are skipped entirely when they already hold the wanted value
- the **README** is compared against the one in the chart and skipped when identical
- the **icon** is copied to a path derived from the version, so it overwrites itself with the same bytes

Re-patching never goes back to the upstream repository either - it only rewrites what is already in `charts/`
and `assets/`, so there is nothing for it to clobber.

The one thing that does change on a re-patch is the **tgz digest in `index.yaml`**, because the archive is
unpacked and repacked. That is harmless (connected Rancher installs read `index.yaml` fresh), but it is why
the script avoids repacking when it has nothing to write.

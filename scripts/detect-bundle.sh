#!/usr/bin/env bash

# Decide whether a published chart is a bundle - an umbrella chart with several
# extensions vendored inside it - by looking at the chart rather than trusting
# manifest.json to say so.
#
# manifest.json has a `bundle` flag and it still works, but it is a human restating
# something the artifact already declares, and forgetting it turns a clear problem
# into an obscure one. The single-extension path rewrites templates/cr.yaml, which an
# umbrella chart does not have, so the run dies on
# `sed: .../templates/cr.yaml: No such file or directory` and leaves whoever is
# reading the log to work out that the manifest is missing a flag.
#
# One signal, the declared one: `catalog.cattle.io/ui-extensions-bundle-members` in
# Chart.yaml. rancher/dashboard's build-extensions-bundle writes it unconditionally
# for every bundle it builds, and has since the first version of that script, so
# there is no bundle anywhere that predates it. The Extensions screen reads the same
# annotation to spot an install conflict before anything is installed.
#
# There is deliberately no structural fallback. "No templates/ of its own, with
# member charts under charts/" is what a bundle looks like, but inferring from shape
# would leave two definitions of a bundle to keep in step when the annotation already
# settles it - and it is the one the builder and the Dashboard both agree on. A chart
# that somehow has the shape without the annotation is not quietly treated as a
# bundle; it stops the sync with the message in single_cr_file below.
#
# Checked against every chart published in this repository: 168 single extensions,
# none of which carries the annotation.

# is_bundle_chart <chart-dir>
#
# 0 when the chart is a bundle, 1 otherwise. Prints nothing; callers log.
is_bundle_chart() {
  local chart="$1"
  local members

  [ -d "${chart}" ] || return 1

  members=$(yq eval '.annotations."catalog.cattle.io/ui-extensions-bundle-members" // ""' \
    "${chart}/Chart.yaml" 2>/dev/null)

  [ -n "${members}" ] && [ "${members}" != "null" ]
}

# resolve_is_bundle <declared> <chart-dir> <label>
#
# Echoes "true" or "false". `declared` is whatever manifest.json said, and is honoured
# as an explicit override - this only ever turns a missing flag on, never off, so an
# entry that says `bundle: true` behaves exactly as it did before.
resolve_is_bundle() {
  local declared="$1" chart="$2" label="$3"

  if [ "${declared}" == "true" ]; then
    echo "true"
    return 0
  fi

  if is_bundle_chart "${chart}"; then
    echo >&2 "     ! ${label} is a bundle, but manifest.json does not say so - detected from the chart"
    echo >&2 "       Add \"bundle\": true to its manifest entry; the dry run's fixtures rely on it."
    echo "true"
    return 0
  fi

  echo "false"
}

# single_cr_file <chart-dir> <label>
#
# Echoes the templates/cr.yaml every single-extension chart carries, or explains why
# there isn't one and returns 1. Callers must use `|| exit 1`: bundle-catalog does not
# run under `set -e` for its first extension (the first icon download turns it on and
# it stays on), so an unchecked failure there carries on and ships whatever it has.
#
# Without this the same situation is a bare sed error about a missing file, which says
# nothing about the manifest entry that caused it.
single_cr_file() {
  local chart="$1" label="$2" cr="$1/templates/cr.yaml"

  if [ -f "${cr}" ]; then
    echo "${cr}"
    return 0
  fi

  echo >&2 "❌ ${label}: no templates/cr.yaml, so there is no UIPlugin to repoint"
  if [ -d "${chart}/charts" ]; then
    echo >&2 "     It has charts vendored under charts/, so this looks like a bundle whose"
    echo >&2 "     catalog.cattle.io/ui-extensions-bundle-members annotation is missing."
    echo >&2 "     Either republish it with build-extensions-bundle, or set \"bundle\": true"
    echo >&2 "     on its manifest.json entry."
  else
    echo >&2 "     Check what the source repository published for this version."
  fi

  return 1
}

#!/usr/bin/env bash

# Decide whether a published chart is a bundle - an umbrella chart with several
# extensions vendored inside it - by looking at the chart rather than trusting
# manifest.json to say so.
#
# manifest.json has a `bundle` flag and it still works, but it is a human restating
# something the artifact already declares, and forgetting it is not a harmless
# mistake. `sync-charts` runs under `set -e` and dies on the missing templates/cr.yaml
# with nothing but a sed error to explain itself. `bundle-catalog` does not, so it
# prints the same error, carries on, and ships a catalog entry whose members still
# point at the source repository - the air-gapped failure the whole catalog exists to
# avoid.
#
# Two signals, either is enough:
#
#   1. catalog.cattle.io/ui-extensions-bundle-members in Chart.yaml. The declared
#      contract: rancher/dashboard's build-extensions-bundle writes it unconditionally
#      for every bundle it builds, and the Extensions screen reads it to spot an
#      install conflict before anything is installed.
#
#   2. The umbrella shape - no templates/ of its own, and at least one member chart
#      vendored under charts/. Covers anything published before the annotation
#      existed, and is what a bundle structurally *is*.
#
# Signal 2 deliberately requires the parent to have no templates/ of its own. A normal
# extension chart that one day vendors an ordinary Helm dependency keeps its own
# templates/ and so is not mistaken for a bundle.
#
# Checked against every chart published in this repository: 168 single extensions,
# none of which has either signal, and both published security-ui-exts bundles, which
# have both.

# is_bundle_chart <chart-dir>
#
# 0 when the chart is a bundle, 1 otherwise. Prints nothing; callers log.
is_bundle_chart() {
  local chart="$1"
  local members

  [ -d "${chart}" ] || return 1

  members=$(yq eval '.annotations."catalog.cattle.io/ui-extensions-bundle-members" // ""' \
    "${chart}/Chart.yaml" 2>/dev/null)

  if [ -n "${members}" ] && [ "${members}" != "null" ]; then
    return 0
  fi

  if [ ! -d "${chart}/templates" ]; then
    local member_chart
    for member_chart in "${chart}"/charts/*/Chart.yaml; do
      [ -f "${member_chart}" ] && return 0
    done
  fi

  return 1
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

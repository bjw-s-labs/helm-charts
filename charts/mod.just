set quiet := true
set shell := ["bash", "-euo", "pipefail", "-c"]

[private]
default:
  just -l chart

[doc('Refresh the app-template HelmRelease v2 schema from the latest Flux release or a specific tag')]
update-app-template-helmrelease-schema $FLUX_VERSION="latest":
  #!/usr/bin/env bash
  set -euo pipefail
  CHART_DIR="{{ justfile_dir() }}/charts/other/app-template"
  SCHEMA_FILE="$CHART_DIR/schemas/helmrelease-helm-v2.schema.json"
  RELEASE_BASE="https://github.com/fluxcd/flux2/releases"
  if [[ "$FLUX_VERSION" == "latest" ]]; then
    RELEASE_URL="$RELEASE_BASE/latest/download/install.yaml"
  elif [[ "$FLUX_VERSION" =~ ^v[0-9]+\.[0-9]+\.[0-9]+$ ]]; then
    RELEASE_URL="$RELEASE_BASE/download/$FLUX_VERSION/install.yaml"
  else
    echo "Expected latest or a Flux release tag such as v2.10.1." >&2
    exit 1
  fi

  VALUES_REF="$(yq -er '.["$ref"] | select(tag == "!!str" and . != "")' "$CHART_DIR/values.schema.json")"
  TEMP_SCHEMA="$(mktemp "$SCHEMA_FILE.XXXXXX")"
  trap 'rm -f -- "$TEMP_SCHEMA"' EXIT
  curl -fsSL --max-time 60 "$RELEASE_URL" | VALUES_REF="$VALUES_REF" yq -e -o=json '
    select(.kind == "CustomResourceDefinition" and .metadata.name == "helmreleases.helm.toolkit.fluxcd.io")
    | .spec.versions[]
    | select(.name == "v2" and .served == true)
    | .schema.openAPIV3Schema
    | select(.properties.spec.properties.values | tag == "!!map")
    | .properties.spec.properties.values["$ref"] = strenv(VALUES_REF)
  ' - > "$TEMP_SCHEMA"
  python3 -m json.tool "$TEMP_SCHEMA" > /dev/null

  if cmp -s "$TEMP_SCHEMA" "$SCHEMA_FILE"; then
    echo "HelmRelease v2 schema is up to date."
  else
    chmod 644 "$TEMP_SCHEMA"
    mv -- "$TEMP_SCHEMA" "$SCHEMA_FILE"
    echo "Updated $SCHEMA_FILE."
  fi

[doc('Run ct lint --config .ci/ct/ct.yaml --charts charts/CHART')]
lint CHART: build-tools
  #!/usr/bin/env bash
  set -euo pipefail
  REPO_ROOT="{{ justfile_dir() }}"
  CHART_DIR="$REPO_ROOT/charts/{{CHART}}"
  [ -d "$CHART_DIR" ] || { echo "Chart directory not found: $CHART_DIR"; exit 1; }
  BACKUP_DIR="$(mktemp -d)"
  cp -a "$CHART_DIR" "$BACKUP_DIR/chart"
  restore() { status=$?; rm -rf "$CHART_DIR"; cp -a "$BACKUP_DIR/chart" "$CHART_DIR"; rm -rf "$BACKUP_DIR"; exit "$status"; }
  trap restore EXIT
  python3 "$REPO_ROOT/.ci/scripts/prepare-schema-refs.py" --repository bjw-s-labs/helm-charts --root "$REPO_ROOT" --path "charts/{{CHART}}"
  if [[ -n "${COMMON_LIBRARY_LOCATION:-}" ]]; then
    ( cd "$CHART_DIR" && bash "$REPO_ROOT/.ci/scripts/use-local-common.sh" )
  fi
  if [[ -f "$CHART_DIR/values.schema.json" ]]; then
    "$REPO_ROOT/tools/helm-schema-tools/helm-schema-tools" dereference \
      --schema "$CHART_DIR/values.schema.json" \
      --output "$CHART_DIR/values.schema.json" \
      --schema-root "$REPO_ROOT/charts"
  fi
  ( cd "$REPO_ROOT" && ct lint --config .ci/ct/ct.yaml --charts "charts/{{CHART}}" )

[doc('Run helm unittest -f "unittests/GLOB" against the chart test harness')]
unit-test CHART GLOB="**/*_test.yaml": build-tools
  #!/usr/bin/env bash
  set -euo pipefail
  PLUGIN_VERSION="1.1.2"
  REPO_ROOT="{{ justfile_dir() }}"
  CHART_DIR="$REPO_ROOT/charts/{{CHART}}"
  [ -d "$CHART_DIR" ] || { echo "Chart directory not found: $CHART_DIR"; exit 1; }
  CHART_TYPE="$(yq eval '.type // "application"' "$CHART_DIR/Chart.yaml")"
  if [ "$CHART_TYPE" = "library" ]; then TEST_CHART="$CHART_DIR/test-chart"; else TEST_CHART="$CHART_DIR"; fi
  [ -d "$TEST_CHART" ] || { echo "Test chart directory not found: $TEST_CHART"; exit 1; }
  BACKUP_DIR="$(mktemp -d)"
  cp -a "$CHART_DIR" "$BACKUP_DIR/chart"
  restore() { status=$?; rm -rf "$CHART_DIR"; cp -a "$BACKUP_DIR/chart" "$CHART_DIR"; rm -rf "$BACKUP_DIR"; exit "$status"; }
  trap restore EXIT
  python3 "$REPO_ROOT/.ci/scripts/prepare-schema-refs.py" --repository bjw-s-labs/helm-charts --root "$REPO_ROOT" --path "charts/{{CHART}}"
  if [[ -n "${COMMON_LIBRARY_LOCATION:-}" ]]; then
    ( cd "$TEST_CHART" && bash "$REPO_ROOT/.ci/scripts/use-local-common.sh" )
  fi
  if [[ -f "$CHART_DIR/values.schema.json" ]]; then
    "$REPO_ROOT/tools/helm-schema-tools/helm-schema-tools" dereference \
      --schema "$CHART_DIR/values.schema.json" \
      --output "$CHART_DIR/values.schema.json" \
      --schema-root "$REPO_ROOT/charts"
  fi
  if ! helm plugin list | awk -v version="$PLUGIN_VERSION" '$1 == "unittest" && $2 == version { found=1 } END { exit !found }'; then
    helm plugin uninstall unittest || true
    helm plugin install https://github.com/helm-unittest/helm-unittest.git --version "v${PLUGIN_VERSION}" --verify=false
  fi
  ( cd "$TEST_CHART" && helm dep update )
  ( cd "$TEST_CHART" && helm unittest -f "unittests/{{GLOB}}" . )

[doc('Run ct install --config .ci/ct/ct.yaml --charts TEST_CHART')]
integration-test CHART: build-tools
  #!/usr/bin/env bash
  set -euo pipefail
  REPO_ROOT="{{ justfile_dir() }}"
  CHART_DIR="$REPO_ROOT/charts/{{CHART}}"
  [ -d "$CHART_DIR" ] || { echo "Chart directory not found: $CHART_DIR"; exit 1; }
  CHART_TYPE="$(yq eval '.type // "application"' "$CHART_DIR/Chart.yaml")"
  if [ "$CHART_TYPE" = "library" ]; then TEST_CHART="$CHART_DIR/test-chart"; TEST_CHART_RELATIVE="charts/{{CHART}}/test-chart"; else TEST_CHART="$CHART_DIR"; TEST_CHART_RELATIVE="charts/{{CHART}}"; fi
  [ -d "$TEST_CHART" ] || { echo "Test chart directory not found: $TEST_CHART"; exit 1; }
  BACKUP_DIR="$(mktemp -d)"
  cp -a "$CHART_DIR" "$BACKUP_DIR/chart"
  restore() { status=$?; rm -rf "$CHART_DIR"; cp -a "$BACKUP_DIR/chart" "$CHART_DIR"; rm -rf "$BACKUP_DIR"; exit "$status"; }
  trap restore EXIT
  python3 "$REPO_ROOT/.ci/scripts/prepare-schema-refs.py" --repository bjw-s-labs/helm-charts --root "$REPO_ROOT" --path "charts/{{CHART}}"
  if [[ -n "${COMMON_LIBRARY_LOCATION:-}" ]]; then
    ( cd "$TEST_CHART" && bash "$REPO_ROOT/.ci/scripts/use-local-common.sh" )
  fi
  if [[ -f "$CHART_DIR/values.schema.json" ]]; then
    "$REPO_ROOT/tools/helm-schema-tools/helm-schema-tools" dereference \
      --schema "$CHART_DIR/values.schema.json" \
      --output "$CHART_DIR/values.schema.json" \
      --schema-root "$REPO_ROOT/charts"
  fi
  ( cd "$REPO_ROOT" && ct install --config .ci/ct/ct.yaml --charts "$TEST_CHART_RELATIVE" )

[doc('Render a chart with helm template')]
template CHART *ARGS: build-tools
  #!/usr/bin/env bash
  set -euo pipefail
  REPO_ROOT="{{ justfile_dir() }}"
  CHART_DIR="$REPO_ROOT/charts/{{CHART}}"
  [ -d "$CHART_DIR" ] || { echo "Chart directory not found: $CHART_DIR"; exit 1; }
  CHART_TYPE="$(yq eval '.type // "application"' "$CHART_DIR/Chart.yaml")"
  if [ "$CHART_TYPE" = "library" ]; then TEST_CHART="$CHART_DIR/test-chart"; else TEST_CHART="$CHART_DIR"; fi
  [ -d "$TEST_CHART" ] || { echo "Test chart directory not found: $TEST_CHART"; exit 1; }
  BACKUP_DIR="$(mktemp -d)"
  cp -a "$CHART_DIR" "$BACKUP_DIR/chart"
  restore() { status=$?; rm -rf "$CHART_DIR"; cp -a "$BACKUP_DIR/chart" "$CHART_DIR"; rm -rf "$BACKUP_DIR"; exit "$status"; }
  trap restore EXIT
  python3 "$REPO_ROOT/.ci/scripts/prepare-schema-refs.py" --repository bjw-s-labs/helm-charts --root "$REPO_ROOT" --path "charts/{{CHART}}"
  if [[ -n "${COMMON_LIBRARY_LOCATION:-}" ]]; then
    ( cd "$TEST_CHART" && bash "$REPO_ROOT/.ci/scripts/use-local-common.sh" )
  fi
  if [[ -f "$CHART_DIR/values.schema.json" ]]; then
    "$REPO_ROOT/tools/helm-schema-tools/helm-schema-tools" dereference \
      --schema "$CHART_DIR/values.schema.json" \
      --output "$CHART_DIR/values.schema.json" \
      --schema-root "$REPO_ROOT/charts"
  fi
  ( cd "$TEST_CHART" && helm dep update )
  ( cd "$TEST_CHART" && helm template {{ARGS}} . )

[doc('DEPRECATED: alias for chart::unit-test with the same chart and glob')]
test CHART GLOB="**/*_test.yaml":
  just chart::unit-test "{{CHART}}" "{{GLOB}}"

[doc('Clean up chart dependency artifacts (Chart.lock files and nested charts/ dirs)')]
cleanup:
    @find charts/ -mindepth 1 -type f -name 'Chart.lock' -print0 | xargs -0 rm -f
    @find charts/ -mindepth 1 -type d -name charts -print0 | xargs -0 rm -rf

[doc('Build the helm-schema-tools binary')]
build-tools:
  #!/usr/bin/env bash
  set -euo pipefail
  TOOL_DIR="{{ justfile_dir() }}/tools/helm-schema-tools"
  just log info "Building helm-schema-tools..."
  cd "$TOOL_DIR"
  go build -o helm-schema-tools ./cmd/helm-schema-tools

[doc('Generate values.yaml from JSON schema')]
generate-values CHART="library/common": build-tools
  #!/usr/bin/env bash
  set -euo pipefail
  REPO_ROOT="{{ justfile_dir() }}"
  CHART_DIR="$REPO_ROOT/charts/{{CHART}}"
  [ -d "$CHART_DIR" ] || { echo "Chart directory not found: $CHART_DIR"; exit 1; }
  echo "Generating values.yaml for $CHART_DIR..."
  cd "$CHART_DIR"
  "$REPO_ROOT/tools/helm-schema-tools/helm-schema-tools" generate values \
    --schema values.schema.json \
    --output values.yaml

[doc('Check that committed values.yaml is up-to-date with the schema')]
check-values CHART="library/common": build-tools
  #!/usr/bin/env bash
  set -euo pipefail
  REPO_ROOT="{{ justfile_dir() }}"
  CHART_DIR="$REPO_ROOT/charts/{{CHART}}"
  TOOL="$REPO_ROOT/tools/helm-schema-tools/helm-schema-tools"
  [ -d "$CHART_DIR" ] || { echo "Chart directory not found: $CHART_DIR"; exit 1; }

  TMPFILE=$(mktemp)
  trap 'rm -f "$TMPFILE"' EXIT
  cd "$CHART_DIR"
  "$TOOL" generate values --schema values.schema.json --output "$TMPFILE"
  if ! diff -q values.yaml "$TMPFILE" > /dev/null 2>&1; then
    echo "values.yaml is out of date. Run: just chart::generate-values {{CHART}}"
    diff --color values.yaml "$TMPFILE" || true
    exit 1
  fi
  echo "values.yaml is up-to-date."

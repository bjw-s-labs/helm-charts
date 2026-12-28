# Project Overview

This repository contains Helm charts developed for running applications in Kubernetes clusters. The core of this repository is the **common library chart** (`charts/library/common`), which provides reusable Helm template functions that other charts can depend on.

## Repository Structure

```
charts/
├── library/
│   └── common/              # Core library chart (type: library)
│       ├── templates/       # Helm template definitions
│       │   ├── classes/     # Resource class definitions (one per Kubernetes resource type)
│       │   ├── lib/         # Library functions organized by resource type
│       │   ├── loader/      # Chart initialization and value loading
│       │   ├── render/      # Rendering logic for each resource type
│       │   └── values/      # Default values processing
│       ├── test-chart/      # Test wrapper chart for unit testing
│       │   └── unittests/   # helm-unittest test suites
│       ├── schemas/         # JSON schemas for values
│       └── values.schema.json  # Main values schema
└── other/
    ├── app-template/        # Application template chart (uses common library)
    └── multus/              # Multus CNI chart
```

## Architecture

### Library Chart Pattern

The `common` library chart follows a modular architecture:

1. **Classes** (`templates/classes/`) - Define the structure for each Kubernetes resource type (Deployment, Service, ConfigMap, etc.). Each class is a template that can be included by dependent charts.

2. **Library Functions** (`templates/lib/`) - Organized by resource type, containing:
   - Validation functions (`_validate.tpl`) - Validate user-provided values
   - Field builders - Construct specific fields for resources
   - Helper functions - Utility functions for common operations

3. **Render Functions** (`templates/render/`) - Iterate over user values and render multiple instances of each resource type.

4. **Test Chart** (`test-chart/`) - A wrapper chart that depends on the common library, used exclusively for unit testing with helm-unittest.

### Key Concepts

- **Identifiers**: Each resource instance has a unique identifier used for referencing and error messages
- **Enabled/Disabled**: Resources can be conditionally enabled via `enabled: true/false`
- **Auto-detection**: The library attempts to automatically detect relationships (e.g., which Service a Pod should use) when only one option exists
- **Validation**: Extensive validation ensures users get clear, actionable error messages when misconfiguring values

## Development Workflow

1. **Make changes** to template files in `charts/library/common/templates/`
2. **Update/add tests** in `charts/library/common/test-chart/unittests/`
3. **Run unit tests** via `just chart::unit-test library/common`
   (the deprecated `chart::test` alias remains available for compatibility).
4. **Verify** all tests pass before committing

### Resource and Schema Workflow

- For changes to Kubernetes fields or enums, read [the Kubernetes feature workflow](.agents/skills/helm-chart-k8s-release-features/SKILL.md).
- Before editing, verify the upstream API for the target Kubernetes version.
- Test through the chart's normal entry point with values-schema validation. Validate the rendered manifest against the target Kubernetes API. Report which checks ran.
- New schema files must use the current chart version in their `$id`, and all referenced files must be available at the versioned URL.
- Resource renderers should avoid mutating user values or injecting provider-specific defaults unless the behavior is explicitly documented and tested.
- When changing `charts/library/common/values.schema.json` or any file under `charts/library/common/schemas/**`, you MUST run exactly:
  ```
  just chart::generate-values library/common
  just chart::check-values library/common
  just docs::generate
  ```
- Review the generated `charts/library/common/values.yaml` and generated documentation, and do not commit stale generated artifacts.
- Ensure the `helm-unittest` plugin is installed and run `helm dep update` in the test chart after template changes before running focused unit tests.

### Plain English

- Use plain English in docs, schema descriptions, template comments, and error messages. If the `simple-english` skill is available, use it. Follow the rules below even if the skill is unavailable.
- Use short sentences and active voice. Put the condition before the instruction. Give one action per instruction.
- In schema descriptions and values comments, start with what the field does. Omit lead-ins such as “This field sets.”
- Keep defaults, version requirements, and restrictions that affect what users choose. State each restriction under the field that controls it. Repeat it elsewhere only if the reader needs it there. Do not repeat lists of keys that the schema already shows.
- In template comments, explain why the code behaves that way or what would break if it changed. Do not restate the code. Describe what the code does instead of giving the reader a command.
- Use the shortest complete wording that preserves the facts. Keep a familiar technical term if a longer substitute is less clear.
- Define unfamiliar terms at first use. Preserve exact identifiers, commands, and code examples.

## Defaulting and User Values

- Distinguish absent keys from explicitly empty or partial values; a missing key is not the same as an empty value.
- Use presence checks such as `hasKey` when absence has semantic meaning.
- Preserve explicitly configured selectors and objects instead of overwriting them with derived or auto-detected values.
- Test absent, explicit empty, `matchLabels`, `matchExpressions`, and templated values when relevant.

## Development Environment

### Tools

- All development tools are managed via `mise` (see `.mise.toml`)
- Never assume tools are globally installed
- Run `mise install` to install all required tools

---

# Error Message Guidelines

All error messages in Helm templates MUST follow structured logging principles:

## Format

```
"ResourceType 'identifier': Problem description. Actionable suggestion."
```

## Rules

1. **Single-line only** - Never use multiline error messages. helm-unittest's YAML parsing doesn't handle them well.
2. **Start with resource context** - Always begin with the resource type and identifier (e.g., `Controller 'main':`, `Service 'api':`)
3. **Clear problem description** - Explain what's wrong in plain language
4. **Actionable guidance** - End with specific instructions on how to fix the issue, including the full path in the values file when possible

## Examples

### Good
```go
{{- fail (printf "Container '%s': Image repository is required. Specify the repository under 'controllers.%s.containers.%s.image.repository'." $containerObject.identifier $controllerObject.identifier $containerObject.identifier) }}
```

### Bad
```go
{{- fail "No image repository specified" }}  // Missing context and guidance
{{- fail (printf "Error in controller %s:\n  Container %s is missing image repository" ...) }}  // Multiline
```

## Testing

- Run all unit tests via: `just chart::unit-test library/common`
- Run specific unit tests via glob pattern: `just chart::unit-test library/common "container/*_test.yaml"`
  - Examples:
    - `just chart::unit-test library/common "container/*_test.yaml"` - Run all container tests
    - `just chart::unit-test library/common "pod/field_*_test.yaml"` - Run all pod field tests
    - `just chart::unit-test library/common "**/field_env_*_test.yaml"` - Run all env-related tests
- `chart::test` is a deprecated compatibility alias for `chart::unit-test` and
  forwards the same chart and glob arguments.
- Run local chart integration validation via
  `just chart::integration-test library/common`; it uses chart-testing 3.14.0's
  `ct install` command (not `ct test`). Actually running it requires a
  configured cluster; the recipe's dry-run and static checks do not require a
  cluster.
- Bats is unavailable in the development environment and is not required for
  validation; use the documented Just dry-run and static checks instead.
- All validation changes MUST include corresponding unit test updates
- Error messages in tests should match exactly (use `errorMessage` not `errorPattern` when possible)

---

# Code Conventions

## Template Function Naming

All library functions follow a strict naming convention:

```
bjw-s.common.lib.<resource>.<function>
```

Examples:
- `bjw-s.common.lib.controller.validate` - Validates controller values
- `bjw-s.common.lib.pod.field.serviceAccountName` - Returns the serviceAccountName field
- `bjw-s.common.lib.service.primaryForController` - Finds the primary service for a controller

## Common Patterns

### Context Passing

Functions receive context via a dict with standardized keys:

```go
{{- $ctx := dict "rootContext" $ "controllerObject" $controller "containerObject" $container -}}
{{- include "bjw-s.common.lib.container.validate" $ctx -}}
```

- `rootContext` - The root Helm context (`.`)
- `object` - The object being processed (controller, service, etc.)
- Additional context-specific keys as needed

### Validation Functions

Validation functions:
- Are defined in `_validate.tpl` files
- Are called early in the rendering process
- Fail fast with clear error messages
- Don't return values (only fail or pass)

### Field Builder Functions

Field builder functions:
- Are defined in `fields/` subdirectories
- Return YAML fragments that are merged into the final resource
- Handle conditional logic and defaults
- Use the path-aware evaluator for values covered by `global.templateEvaluation`. Preserve path exclusions and the configured pass limit. Do not bypass these settings with a direct `tpl` call.

### Enable/Disable Pattern

Resources follow this pattern for conditional rendering:

```go
{{- $enabled := true -}}
{{- if hasKey $values "enabled" -}}
  {{- $enabled = $values.enabled -}}
{{- end -}}
{{- if $enabled -}}
  {{/* render resource */}}
{{- end -}}
```

### Identifier-based Lookups

When referencing other resources by identifier:

```go
{{- $configMap := include "bjw-s.common.lib.configMap.getByIdentifier" (dict "rootContext" $rootContext "id" .configMap) | fromYaml -}}
{{- if empty $configMap -}}
  {{- fail (printf "No ConfigMap found with identifier '%s'" .configMap) -}}
{{- end -}}
```

## File Organization

- `_validate.tpl` - Validation logic for a resource type
- `fields/_*.tpl` - Individual field builders
- `_*.tpl` (in lib directories) - Helper functions and utilities
- Test files mirror the structure: `unittests/<resource>/field_<name>_test.yaml`

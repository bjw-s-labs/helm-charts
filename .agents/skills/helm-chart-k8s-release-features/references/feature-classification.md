# Classifying Kubernetes release changes

## When to Use

Use this table after you identify a Kubernetes release change that can affect chart users.

| Classification | Signal | Chart action |
|---|---|---|
| Stable or beta, on by default | A new optional field is on by default from a known minor | If support starts at that minor, add a render gate there |
| Existing renderer with an earlier opt-in path | The renderer passes through an explicit value, and the task includes the earlier minor with the feature gate enabled | Allow the value in the schema, document both cases, and preserve the default |
| Other alpha or opt-in beta | The cluster administrator must enable a feature gate | Defer support or use an escape hatch such as `rawResource` |
| Existing behavior changes | Kubernetes changes the meaning or validation of a supported field | Add a changelog and README note, with no template change |
| Cluster-side only | The change affects Kubernetes internals, `kubectl`, or operations without a chart API change | Leave the chart unchanged |
| New resource kind or API group | A new kind is available only when the cluster serves its API | Consider a new renderer and schema. Use `Capabilities.APIVersions.Has "group/v1/Kind"` when the served API determines support |

---
title: "Default Pod Options"
description: "Configure default options that apply to all Pods in the chart"
---

You can set default Pod options under the `defaultPodOptions` key. The chart applies these options to all Pods in the chart values.

To see which fields you can set, read the chart values schema for your Common library version. The latest version is here: <https://github.com/bjw-s-labs/helm-charts/blob/main/charts/library/common/schemas/pod.json>

## Default value strategies

### Overwrite

The default strategy is `overwrite`. If a controller has an entry for a default Pod option, the Pod-specific configuration overwrites the default entry entirely.

To set this behavior explicitly, set `defaultPodOptionsStrategy` to `overwrite`.

An (abbreviated) example of the `overwrite` strategy:

```yaml
defaultPodOptions:
  resources:
    requests:
      memory: 1Gi
      cpu: 150m

controllers:
  main:
    pod:
      resources:
        requests:
          cpu: 100m

    containers:
      main: ...
```

The `resources` field on the `main` Deployment then looks like this:

```yaml
resources:
  requests:
    cpu: 100m
```

### Merge

An alternative strategy is `merge`. If a Pod has an entry for a default Pod option, the chart merges the default entry with the Pod-specific configuration.

To set this behavior explicitly, set `defaultPodOptionsStrategy` to `merge`.

An (abbreviated) example of the `merge` strategy:

```yaml
defaultPodOptionsStrategy: merge
defaultPodOptions:
  resources:
    requests:
      memory: 1Gi
      cpu: 150m

controllers:
  main:
    pod:
      resources:
        requests:
          cpu: 100m

    containers:
      main: ...
```

The `resources` field on the `main` Deployment then looks like this:

```yaml
resources:
  requests:
    memory: 1Gi
    cpu: 100m
```

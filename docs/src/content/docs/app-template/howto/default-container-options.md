---
title: "Default Container Options"
description: "Configure default options that apply to all containers in a controller"
---

You can set default container options under the `controllers.*.defaultContainerOptions` key. The chart applies these options to all containers in the controller.

You can set these fields at this level:

- `args`
- `command`
- `env`
- `envFrom`
- `image`
- `resources`
- `securityContext`

## Only applying to regular containers

By default, the `defaultContainerOptions` apply to both `initContainers` and regular `containers`.
If you want to apply the default options only to regular containers, set `controllers.*.applyDefaultContainerOptionsToInitContainers` to `false`.

## Default value strategies

### Overwrite

The default strategy is `overwrite`. If a container has an entry for a default container option, the container-specific configuration overwrites the default entry entirely.

To set this behavior explicitly, set `controllers.*.defaultContainerOptionsStrategy` to `overwrite`.

An (abbreviated) example of the `overwrite` strategy:

```yaml
controllers:
  main:
    defaultContainerOptions:
      resources:
        requests:
          memory: 1Gi
          cpu: 150m

    containers:
      main:
        ...
        resources:
          requests:
            cpu: 100m
```

The `resources` field on the `main` container then looks like this:

```yaml
resources:
  requests:
    cpu: 100m
```

### Merge

An alternative strategy is `merge`. If a container has an entry for a default container option, the chart merges the default entry with the container-specific configuration.

To set this behavior explicitly, set `defaultContainerOptionsStrategy` to `merge`.

An (abbreviated) example of the `merge` strategy:

```yaml
controllers:
  main:
    defaultContainerOptionsStrategy: merge
    defaultContainerOptions:
      resources:
        requests:
          memory: 1Gi
          cpu: 150m

    containers:
      main:
        ...
        resources:
          requests:
            cpu: 100m
```

The `resources` field on the `main` container then looks like this:

```yaml
resources:
  requests:
    memory: 1Gi
    cpu: 100m
```

---
title: "Environment Variables"
description: "How to configure environment variables for containers using the app-template chart"
sidebar:
  label: "Environment Variables"
---

## Set environment variables directly

You can set environment variables for a container in several ways. The simplest way is to define them in the container settings with the `env` field. You can use a list of key/value items or a dictionary of items:

**List of key / values items:**

```yaml
containers:
  main:
    env:
      - name: ENV_VAR_NAME
        value: "value"
      - name: ANOTHER_ENV_VAR
        value: "another value"
```

**Dictionary style:**

```yaml
containers:
  main:
    env:
      ENV_VAR_NAME: "value"
      ANOTHER_ENV_VAR: "another value"
```

### Environment variables ordering

Sometimes the order of the environment variables matters. For example, a variable can depend on another variable. See [dependent environment variables](https://kubernetes.io/docs/tasks/inject-data-application/define-interdependent-environment-variables/) in the Kubernetes documentation. In those cases, you can define the dependency with the `dependsOn` field:

```yaml
containers:
  main:
    env:
      STATIC_ENV: 1
      DYNAMIC_ENV:
        valueFrom:
          fieldRef:
            fieldPath: spec.nodeName
        dependsOn: STATIC_ENV
      ORDERED_ENV:
        value: true
        dependsOn: STATIC_ENV
      DEPENDENT_ENV:
        value: moo_two
        dependsOn:
          - DYNAMIC_ENV
          - ORDERED_ENV
```

## ConfigMaps

You can also create a ConfigMap for shared environment variables:

```yaml
configMaps:
  app-config:
    data:
      ENV_VAR_NAME: "value"
      ANOTHER_ENV_VAR: "another value"

controllers:
  main:
    containers:
      main:
        envFrom:
          - configMapRef:
              # Reference an app-template ConfigMap
              identifier: app-config

              # Reference a preexisting ConfigMap
              # name: preexisting-configmap-name
```

## Secrets

You manage Secrets in the same way:

```yaml
secrets:
  app-secrets:
    SECRET_KEY: "s3cr3t"
controllers:
  main:
    containers:
      main:
        envFrom:
          - secretRef:
              identifier: app-secrets
```

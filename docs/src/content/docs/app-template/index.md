---
title: "App Template"
description: "A Helm chart to deploy any application using the common library"
---

App Template is a Helm chart that works with the Common Library to deploy any application in Kubernetes. Helm [library charts](https://helm.sh/docs/topics/library_charts/) cannot be installed directly. App Template is a ready-to-use wrapper that uses the resource rendering functions of the Common Library.

## How it works

The App Template chart reads standard Kubernetes resource definitions from your `values.yaml` and passes them to the Common Library. The Common Library renders the matching Kubernetes manifests, such as Deployments, Services, and ConfigMaps.

App Template handles the deployment structure and the user-facing configuration. The Common Library handles the logic that renders the Kubernetes resources.

## Quick example

The following example `values.yaml` file deploys [vaultwarden](https://github.com/dani-garcia/vaultwarden):

```yaml
controllers:
  main:
    strategy: Recreate

    containers:
      main:
        image:
          repository: vaultwarden/server
          tag: 1.25.2

        env:
          DATA_FOLDER: "config"

service:
  main:
    controller: main
    ports:
      http:
        port: 80
      websocket:
        enabled: true
        port: 3012

ingress:
  main:
    hosts:
      - host: vaultwarden.example.com
        paths:
          - path: /
            pathType: Prefix
            service:
              identifier: main
              port: http

persistence:
  config:
    type: persistentVolumeClaim
    accessMode: ReadWriteOnce
    size: 1Gi
    globalMounts:
      - path: /config
```

## Next steps

- [Get started](/helm-charts/docs/app-template/getting-started/) with deploying your first application
- Browse the [How-to guides](/helm-charts/docs/app-template/howto/) for common configuration patterns
- Explore [Examples](/helm-charts/docs/app-template/examples/) for complex deployments
- View the [Values Reference](/helm-charts/docs/app-template/reference/) for all available options

## Source code

You can find the source code for both charts here:

- [App Template](https://github.com/bjw-s-labs/helm-charts/tree/main/charts/other/app-template)
- [Common Library](https://github.com/bjw-s-labs/helm-charts/tree/main/charts/library/common)

---
title: "Helm Templates"
description: "How to use Helm template expressions in common library values"
sidebar:
  label: "Helm Templates"
---

Some fields in the common library `values.yaml` accept Helm templates. The field description often notes this with a remark similar to `Helm template enabled`.

When you use a Helm template in such a field, the chart sets the field value to the output of the template.

## Example

Given the following `values.yaml`

```yaml
containers:
  subcleaner:
    name: subcleaner

    image:
      repository: k8s.gcr.io/git-sync/git-sync
      tag: {{.Chart.AppVersion}}

    args:
      - --repo=https://github.com/KBlixt/subcleaner.git
      - --branch=master
      - --depth=1
      - --root=/add-ons/subcleaner
```

The chart renders this as follows:

```yaml
containers:
  subcleaner:
    name: subcleaner

    image:
      repository: k8s.gcr.io/git-sync/git-sync
      tag: v3.6.2

    args:
      - --repo=https://github.com/KBlixt/subcleaner.git
      - --branch=master
      - --depth=1
      - --root=/add-ons/subcleaner
```

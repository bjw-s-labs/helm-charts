{{- /*
AtomicWriteVolumeUserFields (beta, enabled by default in Kubernetes 1.38).
Keeps the per-item "user" UID field only on clusters >= 1.38 and strips it otherwise.
*/ -}}
{{- define "bjw-s.common.lib.pod.field.atomicWriteUserFields.items" -}}
  {{- $gte38 := ge (.rootContext.Capabilities.KubeVersion.Minor | int) 38 -}}
  {{- $items := list -}}
  {{- range .items -}}
    {{- if $gte38 -}}
      {{- $items = append $items . -}}
    {{- else -}}
      {{- $items = append $items (omit . "user") -}}
    {{- end -}}
  {{- end -}}
  {{- $items | toYaml -}}
{{- end -}}

{{- /*
AtomicWriteVolumeUserFields (beta, enabled by default in Kubernetes 1.38).
Stop if a source sets defaultUser. If the Kubernetes version is less than 1.38, remove user from the items.
*/ -}}
{{- define "bjw-s.common.lib.pod.field.atomicWriteUserFields.sources" -}}
  {{- $rootContext := .rootContext -}}
  {{- $gte38 := ge ($rootContext.Capabilities.KubeVersion.Minor | int) 38 -}}
  {{- $sources := list -}}
  {{- range .sources -}}
    {{- $src := deepCopy . -}}
    {{- range $kind := list "configMap" "secret" "downwardAPI" -}}
      {{- if hasKey $src $kind -}}
        {{- if hasKey (get $src $kind) "defaultUser" -}}
          {{- fail (printf "Persistence '%s': A projected %s source does not support defaultUser. Set 'persistence.%s.defaultUser' or set user on individual source items." $.identifier $kind $.identifier) -}}
        {{- end -}}
        {{- if and (not $gte38) (hasKey (get $src $kind) "items") -}}
          {{- $_ := set (get $src $kind) "items" (include "bjw-s.common.lib.pod.field.atomicWriteUserFields.items" (dict "rootContext" $rootContext "items" (get $src $kind).items) | fromYamlArray) -}}
        {{- end -}}
      {{- end -}}
    {{- end -}}
    {{- $sources = append $sources $src -}}
  {{- end -}}
  {{- $sources | toYaml -}}
{{- end -}}

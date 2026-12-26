{{/*
Resolve Secret data once so the manifest and pod checksum use the same values.
*/}}
{{- define "bjw-s.common.lib.secret.resolveData" -}}
  {{- $rootContext := .rootContext -}}
  {{- $secretObject := .secretObject -}}
  {{- $cache := $rootContext.ResolvedSecretData | default dict -}}
  {{- $cacheKey := printf "%s/%s" $rootContext.Release.Namespace $secretObject.name -}}
  {{- if not (hasKey $cache $cacheKey) -}}
    {{- $data := dict -}}
    {{- $existingData := dict -}}
    {{- $lookedUp := false -}}
    {{- range $key, $entry := $secretObject.data -}}
      {{- if kindIs "map" $entry -}}
        {{- $reuse := and $entry.preferExistingSecret $rootContext.Release.IsUpgrade -}}
        {{- if and $reuse (not $lookedUp) -}}
          {{- $existing := lookup "v1" "Secret" $rootContext.Release.Namespace $secretObject.name -}}
          {{- if kindIs "string" $existing -}}
            {{- $existing = fromYaml $existing -}}
          {{- end -}}
          {{- if $existing -}}
            {{- $existingData = $existing.data | default dict -}}
          {{- end -}}
          {{- $lookedUp = true -}}
        {{- end -}}
        {{- if and $reuse (hasKey $existingData $key) -}}
          {{- $_ := set $data $key (index $existingData $key) -}}
        {{- else -}}
          {{- $_ := set $data $key (tpl $entry.value $rootContext) -}}
        {{- end -}}
      {{- else -}}
        {{- $_ := set $data $key $entry -}}
      {{- end -}}
    {{- end -}}
    {{- $_ := set $cache $cacheKey $data -}}
    {{- $_ := set $rootContext "ResolvedSecretData" $cache -}}
  {{- end -}}
  {{- toYaml (index $cache $cacheKey) -}}
{{- end -}}

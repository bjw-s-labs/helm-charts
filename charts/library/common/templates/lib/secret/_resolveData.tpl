{{/*
Resolve Secret data once so the manifest and pod checksum use the same values.
*/}}
{{- define "bjw-s.common.lib.secret.resolveData" -}}
  {{- $rootContext := .rootContext -}}
  {{- $secretObject := .secretObject -}}
  {{- $field := .field | default "data" -}}
  {{- $cache := $rootContext.ResolvedSecretData | default dict -}}
  {{- $cacheKey := printf "%s/%s/%s" $rootContext.Release.Namespace $secretObject.name $field -}}
  {{- if not (hasKey $cache $cacheKey) -}}
    {{- $data := dict -}}
    {{- $existingData := dict -}}
    {{- $lookedUp := false -}}
    {{- range $key, $entry := index $secretObject $field -}}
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
          {{- $value := index $existingData $key -}}
          {{- if eq $field "stringData" -}}
            {{- $value = b64dec $value -}}
          {{- end -}}
          {{- $_ := set $data $key $value -}}
        {{- else -}}
          {{- $settings := $rootContext.TemplateRendering | default dict -}}
          {{- $fallback := include "bjw-s.common.values.evaluateTemplate" (dict
            "rootContext" $rootContext "value" $entry.value
            "path" (list "secrets" $secretObject.identifier $field $key "value")
            "passes" (dig "passes" 1 $settings) "excludePaths" (dig "excludePaths" list $settings)
          ) | fromJson -}}
          {{- $_ := set $data $key $fallback.value -}}
        {{- end -}}
      {{- else -}}
        {{- $_ := set $data $key $entry -}}
      {{- end -}}
    {{- end -}}
    {{- $_ := set $cache $cacheKey $data -}}
    {{- $_ := set $rootContext "ResolvedSecretData" $cache -}}
  {{- end -}}
  {{- /* toYaml drops the final newline. Without it, a text value at the end loses its own newline when the output is parsed again. */ -}}
  {{- index $cache $cacheKey | toYaml | printf "%s\n" -}}
{{- end -}}

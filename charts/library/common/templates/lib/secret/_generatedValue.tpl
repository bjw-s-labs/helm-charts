{{/*
Resolve a generated Secret value from an existing Secret or render its template.
*/}}
{{- define "bjw-s.common.lib.secret.generatedValue" -}}
  {{- $rootContext := .rootContext -}}
  {{- $secretObject := .secretObject -}}
  {{- $key := .key -}}
  {{- $settings := .settings -}}
  {{- $cacheKey := printf "%s/%s" $rootContext.Release.Namespace $secretObject.name -}}
  {{- $cache := dict -}}
  {{- if hasKey $rootContext "GeneratedSecretValues" -}}
    {{- $cache = $rootContext.GeneratedSecretValues -}}
  {{- end -}}
  {{- $secretValues := index $cache $cacheKey | default dict -}}

  {{- if hasKey $secretValues $key -}}
    {{- index $secretValues $key -}}
  {{- else -}}
    {{- $persist := true -}}
    {{- if hasKey $settings "persist" -}}
      {{- $persist = $settings.persist -}}
    {{- end -}}
    {{- $value := "" -}}
    {{- $hasValue := false -}}
    {{- if and $persist $rootContext.Release.IsUpgrade -}}
      {{- $existing := lookup "v1" "Secret" $rootContext.Release.Namespace $secretObject.name -}}
      {{- if $existing -}}
        {{- if ne (typeOf $existing) "string" -}}
          {{- $existing = fromYaml (toJson $existing) -}}
        {{- else -}}
          {{- $existing = fromYaml $existing -}}
        {{- end -}}
      {{- end -}}
      {{- if and $existing (hasKey ($existing.data | default dict) $key) -}}
        {{- $value = index $existing.data $key -}}
        {{- $hasValue = true -}}
      {{- end -}}
    {{- end -}}
    {{- if not $hasValue -}}
      {{- $value = b64enc (tpl $settings.template $rootContext) -}}
    {{- end -}}
    {{- $_ := set $secretValues $key $value -}}
    {{- $_ := set $cache $cacheKey $secretValues -}}
    {{- $_ := set $rootContext "GeneratedSecretValues" $cache -}}
    {{- $value -}}
  {{- end -}}
{{- end -}}

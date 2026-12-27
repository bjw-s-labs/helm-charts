{{- define "bjw-s.common.lib.secret.renderStringData" -}}
  {{- $rootContext := .rootContext -}}
  {{- $secretObject := .secretObject -}}
  {{- $plain := dict -}}
  {{- $hasObjects := false -}}
  {{- range $key, $entry := $secretObject.stringData -}}
    {{- if kindIs "map" $entry -}}
      {{- $hasObjects = true -}}
    {{- else -}}
      {{- $_ := set $plain $key $entry -}}
    {{- end -}}
  {{- end -}}
  {{- $rendered := include "bjw-s.common.lib.common.renderString" (dict "value" (toYaml $plain) "rootContext" $rootContext "render" ($secretObject.renderFileContent | default false)) -}}
  {{- if $hasObjects -}}
    {{- $resolved := include "bjw-s.common.lib.secret.resolveData" (dict "rootContext" $rootContext "secretObject" $secretObject "field" "stringData") | fromYaml -}}
    {{- $result := $rendered | fromYaml -}}
    {{- range $key, $entry := $secretObject.stringData -}}
      {{- if kindIs "map" $entry -}}
        {{- $_ := set $result $key (index $resolved $key) -}}
      {{- end -}}
    {{- end -}}
    {{- toYaml $result -}}
  {{- else -}}
    {{- $rendered -}}
  {{- end -}}
{{- end -}}

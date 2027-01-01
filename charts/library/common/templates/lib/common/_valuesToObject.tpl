{{/*
Convert values to an object
*/}}
{{- define "bjw-s.common.lib.valuesToObject" -}}
  {{- $rootContext := .rootContext -}}
  {{- $identifier := .id -}}
  {{- $objectValues := .values -}}
  {{- $itemCount := .itemCount -}}

  {{- $objectName := (include "bjw-s.common.lib.determineResourceNameFromValues" (dict "rootContext" $rootContext "id" $identifier "values" $objectValues "itemCount" $itemCount)) -}}

  {{- $_ := set $objectValues "name" $objectName -}}
  {{- $_ := set $objectValues "identifier" $identifier -}}

  {{- /* toYaml drops the final newline. Without it, a text value at the end loses its own newline when the output is parsed again. */ -}}
  {{- $objectValues | toYaml | printf "%s\n" -}}
{{- end -}}

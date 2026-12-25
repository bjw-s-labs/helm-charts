{{/*
This template serves as a blueprint for all Secret objects that are created
within the common library.
*/}}
{{- define "bjw-s.common.class.secret" -}}
  {{- $rootContext := .rootContext -}}
  {{- $secretObject := .object -}}

  {{- $labels := mergeOverwrite
    (include "bjw-s.common.lib.metadata.allLabels" $rootContext | fromYaml)
    ($secretObject.labels | default dict)
  -}}
  {{- $annotations := mergeOverwrite
    (include "bjw-s.common.lib.metadata.globalAnnotations" $rootContext | fromYaml)
    ($secretObject.annotations | default dict)
  -}}

  {{- $stringData := "" -}}
  {{- with $secretObject.stringData -}}
    {{- $stringData = (toYaml $secretObject.stringData) | trim -}}
  {{- end -}}
{{- $dataMap := dict -}}
{{- range $key, $value := $secretObject.data | default dict -}}
  {{- $_ := set $dataMap $key $value -}}
{{- end -}}
{{- range $key, $settings := $secretObject.generatedData | default dict -}}
  {{- if and (not (hasKey ($secretObject.stringData | default dict) $key)) (not (hasKey $dataMap $key)) -}}
    {{- $_ := set $dataMap $key (include "bjw-s.common.lib.secret.generatedValue" (dict "rootContext" $rootContext "secretObject" $secretObject "key" $key "settings" $settings)) -}}
  {{- end -}}
{{- end -}}
---
apiVersion: v1
kind: Secret
{{- with $secretObject.type }}
type: {{ . }}
{{- end }}
metadata:
  name: {{ $secretObject.name }}
  {{- with $labels }}
  labels:
    {{- range $key, $value := . }}
      {{- printf "%s: %s" $key (include "bjw-s.common.lib.common.renderString" (dict "value" $value "rootContext" $rootContext) | toYaml ) | nindent 4 }}
    {{- end }}
  {{- end }}
  {{- with $annotations }}
  annotations:
    {{- range $key, $value := . }}
      {{- printf "%s: %s" $key (include "bjw-s.common.lib.common.renderString" (dict "value" $value "rootContext" $rootContext) | toYaml ) | nindent 4 }}
    {{- end }}
  {{- end }}
  namespace: {{ $rootContext.Release.Namespace }}
{{- with $stringData }}
stringData: {{- include "bjw-s.common.lib.common.renderString" (dict "value" $stringData "rootContext" $rootContext "render" ($secretObject.renderFileContent | default false)) | nindent 2 }}
{{- end }}
{{- with $dataMap }}
data: {{ toYaml . | nindent 2 }}
{{- end }}
{{- end -}}

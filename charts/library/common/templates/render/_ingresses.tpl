{{/*
Renders the Ingress objects required by the chart.
*/}}
{{- define "bjw-s.common.render.ingresses" -}}
  {{- $rootContext := $ -}}

  {{- /* Generate Ingresses as required */ -}}
  {{- $enabledIngresses := (include "bjw-s.common.lib.ingress.enabledIngresses" (dict "rootContext" $rootContext) | fromYaml ) -}}
  {{- range $identifier := keys $enabledIngresses -}}
    {{- /* Use the object that enabledIngresses already built. A call to getByIdentifier here would build all objects again. */ -}}
    {{- $ingressObject := get $enabledIngresses $identifier -}}

    {{- /* Perform validations on the Ingress before rendering */ -}}
    {{- include "bjw-s.common.lib.ingress.validate" (dict "rootContext" $rootContext "object" $ingressObject) -}}

    {{- /* Include the ingress class */ -}}
    {{- include "bjw-s.common.class.ingress" (dict "rootContext" $ "object" $ingressObject) | nindent 0 -}}
  {{- end -}}
{{- end -}}

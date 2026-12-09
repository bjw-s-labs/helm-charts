{{/*
Renders the ListenerSet objects required by the chart
*/}}
{{- define "bjw-s.common.render.listenerSets" -}}
  {{- $rootContext := $ -}}

  {{- /* Generate named ListenerSets as required */ -}}
  {{- $enabledListenerSets := (include "bjw-s.common.lib.listenerSet.enabledListenerSets" (dict "rootContext" $rootContext) | fromYaml ) -}}
  {{- range $identifier := keys $enabledListenerSets -}}
    {{- /* Use the object that enabledListenerSets already built. A call to getByIdentifier here would build all objects again. */ -}}
    {{- $listenerSetObject := get $enabledListenerSets $identifier -}}

    {{- /* Perform validations on the ListenerSet before rendering */ -}}
    {{- include "bjw-s.common.lib.listenerSet.validate" (dict "rootContext" $rootContext "object" $listenerSetObject) -}}

    {{- /* Include the ListenerSet class */ -}}
    {{- include "bjw-s.common.class.listenerSet" (dict "rootContext" $rootContext "object" $listenerSetObject) | nindent 0 -}}
  {{- end -}}
{{- end -}}

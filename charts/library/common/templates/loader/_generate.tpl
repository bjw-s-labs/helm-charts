{{/*
Secondary entrypoint and primary loader for the common chart
*/}}
{{- define "bjw-s.common.loader.generate" -}}
  {{- $rootContext := $ -}}

  {{- /* Evaluate templates against the post-merge root context. */ -}}
  {{- /* dig needs a plain map. .Values is still Helm's own Values type when values.init did not replace it (no .Values.common). */ -}}
  {{- $plainValues := mustMergeOverwrite (dict) $rootContext.Values -}}
  {{- $passes := dig "global" "templateEvaluation" "passes" 1 $plainValues -}}
  {{- $excludePaths := dig "global" "templateEvaluation" "excludePaths" list $plainValues -}}
  {{- $evaluatedValues := include "bjw-s.common.values.evaluateTemplate" (dict "rootContext" $rootContext "value" (deepCopy $rootContext.Values) "passes" $passes "excludePaths" $excludePaths) | fromJson -}}
  {{- $renderContext := merge (dict) $rootContext -}}
  {{- $_ := set $renderContext "Values" (index $evaluatedValues "value") -}}
  {{- $_ := set $renderContext "TemplateRendering" (dict "valuesRendered" true "passes" $passes "excludePaths" $excludePaths) -}}

  {{- /* Run global chart validations */ -}}
  {{- include "bjw-s.common.lib.chart.validate" $renderContext -}}

  {{- include "bjw-s.common.render.all" $renderContext | nindent 0 -}}
{{- end -}}

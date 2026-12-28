{{/*
Probes used by the container.
*/}}
{{- define "bjw-s.common.lib.container.field.probes" -}}
  {{- $ctx := .ctx -}}
  {{- $rootContext := $ctx.rootContext -}}
  {{- $controllerObject := $ctx.controllerObject -}}
  {{- $containerObject := $ctx.containerObject -}}

  {{- /* Default to empty dict */ -}}
  {{- $enabledProbes := dict -}}

  {{- range $probeName, $probeValues := $containerObject.probes -}}
    {{- /* Disable probe by default, but allow override */ -}}
    {{- $probeEnabled := false -}}
    {{- if hasKey $probeValues "enabled" -}}
      {{- $probeEnabled = $probeValues.enabled -}}
    {{- end -}}

    {{- if $probeEnabled -}}
      {{- $probeDefinition := dict -}}

      {{- if $probeValues.custom -}}
        {{- $parsedProbeSpec := include "bjw-s.common.lib.common.renderString" (dict "value" ($probeValues.spec | toYaml) "rootContext" $rootContext) -}}
        {{- $probeDefinition = $parsedProbeSpec | fromYaml -}}
      {{- else -}}
        {{- $probeSpec := dig "spec" dict $probeValues -}}

        {{- $primaryService := include "bjw-s.common.lib.service.primaryForController" (dict "rootContext" $rootContext "controllerIdentifier" $controllerObject.identifier) | fromYaml -}}
        {{- $primaryServiceDefaultPort := dict -}}
        {{- if $primaryService -}}
          {{- $primaryServiceDefaultPort = include "bjw-s.common.lib.service.primaryPort" (dict "rootContext" $rootContext "serviceObject" $primaryService) | fromYaml -}}
        {{- end -}}

        {{- $_ := set $probeDefinition "initialDelaySeconds" (include "bjw-s.common.lib.defaultKeepNonNullValue" (dict "value" $probeSpec.initialDelaySeconds "default" 0) | int) -}}
        {{- $_ := set $probeDefinition "failureThreshold" (include "bjw-s.common.lib.defaultKeepNonNullValue" (dict "value" $probeSpec.failureThreshold "default" 3) | int) -}}
        {{- $_ := set $probeDefinition "timeoutSeconds" (include "bjw-s.common.lib.defaultKeepNonNullValue" (dict "value" $probeSpec.timeoutSeconds "default" 1) | int) -}}
        {{- $_ := set $probeDefinition "periodSeconds" (include "bjw-s.common.lib.defaultKeepNonNullValue" (dict "value" $probeSpec.periodSeconds "default" 10) | int) -}}

        {{- $probeType := "" -}}
        {{- $probeHeader := "" -}}

        {{- /* Determine probe type */ -}}
        {{- if and (hasKey $probeValues "command") (or (not (hasKey $probeValues "type")) (eq $probeValues.type "AUTO")) -}}
          {{- $probeType = "COMMAND" -}}
        {{- else if eq $probeValues.type "AUTO" -}}
          {{- $probeType = $primaryServiceDefaultPort.protocol -}}
        {{- else -}}
          {{- $probeType = $probeValues.type | default "TCP" -}}
        {{- end -}}

        {{- /* Command probe configuration */ -}}
        {{- if eq $probeType "COMMAND" -}}
          {{- if not $probeValues.command -}}
            {{- fail (printf "Container '%s': Command is required for %s COMMAND probe. Specify 'controllers.%s.containers.%s.probes.%s.command'." $containerObject.identifier $probeName $controllerObject.identifier $containerObject.identifier $probeName) -}}
          {{- end -}}
          {{- $probeHeader = "exec" -}}
          {{- $command := include "bjw-s.common.lib.common.renderString" (dict "value" ($probeValues.command | toYaml) "rootContext" $rootContext) | fromYamlArray -}}
          {{- $_ := set $probeDefinition $probeHeader (dict "command" $command) -}}

        {{- /* HTTP(S) probe configuration */ -}}
        {{- else if or ( eq $probeType "HTTPS" ) ( eq $probeType "HTTP" ) -}}
          {{- $probeHeader = "httpGet" -}}
          {{- $_ := set $probeDefinition $probeHeader (
            dict
              "path" $probeValues.path
              "scheme" $probeType
            )
          -}}
          {{- if and (ge ($rootContext.Capabilities.KubeVersion.Minor | int) 38) $probeValues.protocol -}}
            {{- $protocol := ternary "HTTP1" $probeValues.protocol (eq $probeValues.protocol "HTTP") -}}
            {{- $_ := set (index $probeDefinition $probeHeader) "protocol" $protocol -}}
          {{- end -}}

        {{- /* GRPC probe configuration */ -}}
        {{- else if (eq $probeType "GRPC") -}}
          {{- $probeHeader = "grpc" -}}
          {{- $_ := set $probeDefinition $probeHeader dict -}}
            {{- if $probeValues.service -}}
              {{- $_ := set (index $probeDefinition $probeHeader) "service" $probeValues.service -}}
            {{- end -}}
            {{- if and (ge ($rootContext.Capabilities.KubeVersion.Minor | int) 38) $probeValues.mode -}}
              {{- $mode := ternary "Plaintext" $probeValues.mode (eq $probeValues.mode "PLAINTEXT") -}}
              {{- $_ := set (index $probeDefinition $probeHeader) "mode" $mode -}}
            {{- end -}}

        {{- /* Default to tcpSocket probe */ -}}
        {{- else -}}
          {{- $probeHeader = "tcpSocket" -}}
          {{- $_ := set $probeDefinition $probeHeader dict -}}
        {{- end -}}

        {{- if ne $probeType "COMMAND" -}}
          {{- if $probeValues.port -}}
            {{- if kindIs "float64" $probeValues.port -}}
              {{- $_ := set (index $probeDefinition $probeHeader) "port" $probeValues.port -}}
            {{- else if kindIs "string" $probeValues.port -}}
              {{- $_ := set (index $probeDefinition $probeHeader) "port" (include "bjw-s.common.lib.common.renderString" (dict "value" ( $probeValues.port | toString ) "rootContext" $rootContext)) -}}
            {{- end -}}
          {{- else if $primaryServiceDefaultPort.targetPort -}}
            {{- $_ := set (index $probeDefinition $probeHeader) "port" $primaryServiceDefaultPort.targetPort -}}
          {{- else if $primaryServiceDefaultPort.port -}}
            {{- $_ := set (index $probeDefinition $probeHeader) "port" ($primaryServiceDefaultPort.port | toString | atoi ) -}}
          {{- end -}}
        {{- end -}}
      {{- end -}}

      {{- $httpGet := $probeDefinition.httpGet -}}
      {{- if and (kindIs "map" $httpGet) (eq $httpGet.protocol "HTTP2") -}}
        {{- if eq $httpGet.scheme "HTTPS" -}}
          {{- fail (printf "Container '%s': The %s probe cannot use HTTP2 with HTTPS. Use the HTTP scheme or switch the protocol to HTTP1." $containerObject.identifier $probeName) -}}
        {{- end -}}
        {{- if $httpGet.host -}}
          {{- fail (printf "Container '%s': The %s probe cannot set a host with HTTP2. Remove 'spec.httpGet.host' from the probe or switch 'spec.httpGet.protocol' to HTTP1." $containerObject.identifier $probeName) -}}
        {{- end -}}
      {{- end -}}

      {{- if $probeDefinition -}}
        {{- $_ := set $enabledProbes (printf "%sProbe" $probeName) $probeDefinition -}}
      {{- end -}}
    {{- end -}}
  {{- end -}}

  {{- with $enabledProbes -}}
    {{- . | toYaml -}}
  {{- end -}}
{{- end -}}

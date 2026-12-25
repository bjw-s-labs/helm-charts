{{- /*
Returns the value for annotations
*/ -}}
{{- define "bjw-s.common.lib.pod.metadata.annotations" -}}
  {{- $rootContext := .rootContext -}}
  {{- $controllerObject := .controllerObject -}}

  {{- /* Default annotations */ -}}
  {{- $annotations := merge
    (dict)
  -}}

  {{- /* Include global annotations if specified */ -}}
  {{- if $rootContext.Values.global.propagateGlobalMetadataToPods -}}
    {{- $annotations = merge
      (include "bjw-s.common.lib.metadata.globalAnnotations" $rootContext | fromYaml)
      $annotations
    -}}
  {{- end -}}

  {{- /* Fetch the configured annotations */ -}}
  {{- $ctx := dict "rootContext" $rootContext "controllerObject" $controllerObject -}}
  {{- $podAnnotations := (include "bjw-s.common.lib.pod.getOption" (dict "ctx" $ctx "option" "annotations")) | fromYaml -}}
  {{- if not (empty $podAnnotations) -}}
    {{- $annotations = merge
      $podAnnotations
      $annotations
    -}}
  {{- end -}}

  {{- /* Add configMaps checksum */ -}}
  {{- $configMapsFound := dict -}}
  {{- range $name, $configmap := $rootContext.Values.configMaps -}}
    {{- $configMapEnabled := true -}}
    {{- if hasKey $configmap "enabled" -}}
      {{- $configMapEnabled = $configmap.enabled -}}
    {{- end -}}
    {{- $configMapIncludeInChecksum := true -}}
    {{- if hasKey $configmap "includeInChecksum" -}}
      {{- $configMapIncludeInChecksum = $configmap.includeInChecksum -}}
    {{- end -}}
    {{- /* Check if this controller should get the checksum */ -}}
    {{- $includeChecksumInControllers := list -}}
    {{- if hasKey $configmap "includeChecksumInControllers" -}}
      {{- $includeChecksumInControllers = $configmap.includeChecksumInControllers -}}
    {{- end -}}
    {{- $configMapChecksumAddToController := or (empty $includeChecksumInControllers) (has $controllerObject.identifier $includeChecksumInControllers) -}}
    {{- if and $configMapEnabled $configMapIncludeInChecksum $configMapChecksumAddToController -}}
      {{- $_ := set $configMapsFound $name (include "bjw-s.common.lib.common.renderString" (dict "value" (toYaml $configmap.data) "rootContext" $rootContext "render" ($configmap.renderFileContent | default false)) | sha256sum) -}}
    {{- end -}}
  {{- end -}}
  {{- if $configMapsFound -}}
    {{- $annotations = merge
      (dict "checksum/configMaps" (toYaml $configMapsFound | sha256sum))
      $annotations
    -}}
  {{- end -}}

  {{- /* Add Secrets checksum */ -}}
  {{- $secretsFound := dict -}}
  {{- range $name, $secret := $rootContext.Values.secrets -}}
    {{- $secretEnabled := true -}}
    {{- if hasKey $secret "enabled" -}}
      {{- $secretEnabled = $secret.enabled -}}
    {{- end -}}
    {{- $secretIncludeInChecksum := true -}}
    {{- if hasKey $secret "includeInChecksum" -}}
      {{- $secretIncludeInChecksum = $secret.includeInChecksum -}}
    {{- end -}}
    {{- /* Check if this controller should get the checksum */ -}}
    {{- $includeChecksumInControllers := list -}}
    {{- if hasKey $secret "includeChecksumInControllers" -}}
      {{- $includeChecksumInControllers = $secret.includeChecksumInControllers -}}
    {{- end -}}
    {{- $secretChecksumAddToController := or (empty $includeChecksumInControllers) (has $controllerObject.identifier $includeChecksumInControllers) -}}
    {{- if and $secretEnabled $secretIncludeInChecksum $secretChecksumAddToController -}}
      {{- if or $secret.generatedData $secret.data -}}
        {{- $stringData := include "bjw-s.common.lib.common.renderString" (dict "value" (toYaml ($secret.stringData | default dict)) "rootContext" $rootContext "render" ($secret.renderFileContent | default false)) | fromYaml -}}
        {{- $dataMap := deepCopy ($secret.data | default dict) -}}
        {{- range $key, $settings := $secret.generatedData -}}
          {{- if and (not (hasKey $stringData $key)) (not (hasKey $dataMap $key)) -}}
            {{- $secretObject := include "bjw-s.common.lib.secret.getByIdentifier" (dict "rootContext" $rootContext "id" $name) | fromYaml -}}
            {{- $value := include "bjw-s.common.lib.secret.generatedValue" (dict "rootContext" $rootContext "secretObject" $secretObject "key" $key "settings" $settings) -}}
            {{- $_ := set $dataMap $key $value -}}
          {{- end -}}
        {{- end -}}
        {{- $_ := set $secretsFound $name (toYaml (dict "data" $dataMap "stringData" $stringData) | sha256sum) -}}
      {{- else -}}
        {{- $_ := set $secretsFound $name (include "bjw-s.common.lib.common.renderString" (dict "value" (toYaml $secret.stringData) "rootContext" $rootContext "render" ($secret.renderFileContent | default false)) | sha256sum) -}}
      {{- end -}}
    {{- end -}}
  {{- end -}}
  {{- if $secretsFound -}}
    {{- $annotations = merge
      (dict "checksum/secrets" (toYaml $secretsFound | sha256sum))
      $annotations
    -}}
  {{- end -}}

  {{- if not (empty $annotations) -}}
    {{- include "bjw-s.common.lib.common.renderString" (dict "value" (toYaml $annotations) "rootContext" $rootContext) -}}
  {{- end -}}
{{- end -}}

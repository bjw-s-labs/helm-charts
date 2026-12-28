{{- /*
Returns the value for volumes
*/ -}}
{{- define "bjw-s.common.lib.pod.field.volumes" -}}
  {{- $rootContext := .ctx.rootContext -}}
  {{- $controllerObject := .ctx.controllerObject -}}

  {{- /* Default to empty list */ -}}
  {{- $persistenceItemsToProcess := dict -}}
  {{- $volumes := list -}}

  {{- /* Loop over persistence values */ -}}
  {{- range $identifier, $persistenceValues := $rootContext.Values.persistence -}}
    {{- /* Enable persistence item by default, but allow override */ -}}
    {{- $persistenceEnabled := true -}}
    {{- if hasKey $persistenceValues "enabled" -}}
      {{- $persistenceEnabled = $persistenceValues.enabled -}}
    {{- end -}}

    {{- if $persistenceEnabled -}}
      {{- $hasglobalMounts := not (empty $persistenceValues.globalMounts) -}}
      {{- $globalMounts := dig "globalMounts" list $persistenceValues -}}

      {{- $hasAdvancedMounts := not (empty $persistenceValues.advancedMounts) -}}
      {{- $advancedMounts := dig "advancedMounts" $controllerObject.identifier list $persistenceValues -}}

      {{ if or
        ($hasglobalMounts)
        (and ($hasAdvancedMounts) (not (empty $advancedMounts)))
        (and (not $hasglobalMounts) (not $hasAdvancedMounts))
      -}}
        {{- $_ := set $persistenceItemsToProcess $identifier $persistenceValues -}}
      {{- end -}}
    {{- end -}}
  {{- end -}}

  {{- /* Loop over persistence items */ -}}
  {{- range $identifier, $persistenceValues := $persistenceItemsToProcess -}}
    {{- $volume := dict "name" $identifier -}}

    {{- /* PVC persistence type */ -}}
    {{- if eq (default "persistentVolumeClaim" $persistenceValues.type) "persistentVolumeClaim" -}}
      {{- $pvcName := (include "bjw-s.common.lib.chart.names.fullname" $rootContext) -}}
      {{- if $persistenceValues.existingClaim -}}
        {{- /* Always prefer an existingClaim if that is set */ -}}
        {{- $pvcName = include "bjw-s.common.lib.common.renderString" (dict "value" $persistenceValues.existingClaim "rootContext" $rootContext) -}}
      {{- else -}}
        {{- /* Otherwise refer to the PVC name */ -}}
        {{- $object := (include "bjw-s.common.lib.pvc.getByIdentifier" (dict "rootContext" $rootContext "id" $identifier) | fromYaml) -}}
        {{- $pvcName = get $object "name" -}}
      {{- end -}}
      {{- $_ := set $volume "persistentVolumeClaim" (dict "claimName" $pvcName) -}}

    {{- /* configMap persistence type */ -}}
    {{- else if eq $persistenceValues.type "configMap" -}}
      {{- $objectName := "" -}}
      {{- if $persistenceValues.name -}}
        {{- $objectName = include "bjw-s.common.lib.common.renderString" (dict "value" $persistenceValues.name "rootContext" $rootContext) -}}
      {{- else if $persistenceValues.identifier -}}
        {{- $object := (include "bjw-s.common.lib.configMap.getByIdentifier" (dict "rootContext" $rootContext "id" $persistenceValues.identifier) | fromYaml ) -}}
        {{- if not $object -}}
          {{- fail (printf "Persistence '%s': No ConfigMap found with identifier '%s'. Ensure a ConfigMap with this identifier exists and is enabled under 'configMaps.%s'." $identifier $persistenceValues.identifier $persistenceValues.identifier) -}}
        {{- end -}}
        {{- $objectName = $object.name -}}
      {{- end -}}
      {{- $_ := set $volume "configMap" dict -}}
      {{- $_ := set $volume.configMap "name" $objectName -}}
      {{- with $persistenceValues.defaultMode -}}
        {{- $_ := set $volume.configMap "defaultMode" . -}}
      {{- end -}}
      {{- if ge ($rootContext.Capabilities.KubeVersion.Minor | int) 38 -}}
        {{- if hasKey $persistenceValues "defaultUser" -}}
          {{- $_ := set $volume.configMap "defaultUser" $persistenceValues.defaultUser -}}
        {{- end -}}
      {{- end -}}
      {{- with $persistenceValues.items -}}
        {{- $_ := set $volume.configMap "items" (include "bjw-s.common.lib.pod.field.atomicWriteUserFields.items" (dict "rootContext" $rootContext "items" .) | fromYamlArray) -}}
      {{- end -}}

    {{- /* Secret persistence type */ -}}
    {{- else if eq $persistenceValues.type "secret" -}}
      {{- $objectName := "" -}}
      {{- if $persistenceValues.name -}}
        {{- $objectName = include "bjw-s.common.lib.common.renderString" (dict "value" $persistenceValues.name "rootContext" $rootContext) -}}
      {{- else if $persistenceValues.identifier -}}
        {{- $object := (include "bjw-s.common.lib.secret.getByIdentifier" (dict "rootContext" $rootContext "id" $persistenceValues.identifier) | fromYaml ) -}}
        {{- if not $object -}}
          {{- fail (printf "Persistence '%s': No Secret found with identifier '%s'. Ensure a Secret with this identifier exists and is enabled under 'secrets.%s'." $identifier $persistenceValues.identifier $persistenceValues.identifier) -}}
        {{- end -}}
        {{- $objectName = $object.name -}}
      {{- else if $persistenceValues.externalSecretRef -}}
        {{- $object := (include "bjw-s.common.lib.externalSecret.getByIdentifier" (dict "rootContext" $rootContext "id" $persistenceValues.externalSecretRef) | fromYaml ) -}}
        {{- if not $object -}}
          {{- fail (printf "Persistence '%s': No ExternalSecret found with identifier '%s'. Ensure an ExternalSecret with this identifier exists and is enabled under 'externalSecrets.%s'." $identifier $persistenceValues.externalSecretRef $persistenceValues.externalSecretRef) -}}
        {{- end -}}
        {{- $objectName = include "bjw-s.common.lib.externalSecret.getSecretName" $object -}}
      {{- end -}}
      {{- $_ := set $volume "secret" dict -}}
      {{- $_ := set $volume.secret "secretName" $objectName -}}
      {{- with $persistenceValues.defaultMode -}}
        {{- $_ := set $volume.secret "defaultMode" . -}}
      {{- end -}}
      {{- if ge ($rootContext.Capabilities.KubeVersion.Minor | int) 38 -}}
        {{- if hasKey $persistenceValues "defaultUser" -}}
          {{- $_ := set $volume.secret "defaultUser" $persistenceValues.defaultUser -}}
        {{- end -}}
      {{- end -}}
      {{- with $persistenceValues.items -}}
        {{- $_ := set $volume.secret "items" (include "bjw-s.common.lib.pod.field.atomicWriteUserFields.items" (dict "rootContext" $rootContext "items" .) | fromYamlArray) -}}
      {{- end -}}

    {{- /* emptyDir persistence type */ -}}
    {{- else if eq $persistenceValues.type "emptyDir" -}}
      {{- $_ := set $volume "emptyDir" dict -}}
      {{- with $persistenceValues.medium -}}
        {{- $_ := set $volume.emptyDir "medium" . -}}
      {{- end -}}
      {{- with $persistenceValues.sizeLimit -}}
        {{- $_ := set $volume.emptyDir "sizeLimit" . -}}
      {{- end -}}
      {{- if and (ge ($rootContext.Capabilities.KubeVersion.Minor | int) 38) (hasKey $persistenceValues "mode") -}}
        {{- if not (regexMatch "^0?[0-1]?[0-7]{1,3}$" $persistenceValues.mode) -}}
          {{- fail (printf "Persistence '%s': EmptyDir mode must be an octal string between 0000 and 01777. Set 'persistence.%s.mode' to a quoted octal value such as 0775." $identifier $identifier) -}}
        {{- end -}}
        {{- $_ := set $volume.emptyDir "mode" (printf "0%s" $persistenceValues.mode | toDecimal) -}}
      {{- end -}}

    {{- /* ephemeral persistence type */ -}}
    {{- else if eq $persistenceValues.type "ephemeral" -}}
      {{- $_ := set $volume "ephemeral" dict -}}
      {{- $vct := dict -}}
      {{- $_ := set $vct "spec" dict -}}
      {{- with $persistenceValues.accessMode -}}
        {{- $_ := set $vct.spec "accessModes" (list .) -}}
      {{- end -}}
      {{- with $persistenceValues.storageClass -}}
        {{- $_ := set $vct.spec "storageClassName" . -}}
      {{- end -}}
      {{- with $persistenceValues.size -}}
        {{- $_ := set $vct.spec "resources" (dict "requests" (dict "storage" .)) -}}
      {{- end -}}
      {{- with $persistenceValues.volumeMode -}}
        {{- $_ := set $vct.spec "volumeMode" . -}}
      {{- end -}}
      {{- $_ := set $volume.ephemeral "volumeClaimTemplate" $vct -}}

    {{- /* hostPath persistence type */ -}}
    {{- else if eq $persistenceValues.type "hostPath" -}}
      {{- $_ := set $volume "hostPath" dict -}}
      {{- $_ := set $volume.hostPath "path" (required "hostPath not set" $persistenceValues.hostPath) -}}
      {{- with $persistenceValues.hostPathType }}
        {{- $_ := set $volume.hostPath "type" . -}}
      {{- end -}}

    {{- /* image persistence type */ -}}
    {{- else if and (ge ($rootContext.Capabilities.KubeVersion.Minor | int) 33) (eq $persistenceValues.type "image") -}}
      {{- $_ := set $volume "image" dict -}}
      {{- if kindIs "string" $persistenceValues.image -}}
        {{- $_ := set $volume.image "reference" $persistenceValues.image -}}
      {{- else -}}
        {{- $_ := set $volume.image "reference" (include "bjw-s.common.lib.imageSpecificationToImage" (dict "rootContext" $rootContext "imageSpec" $persistenceValues.image)) -}}
      {{- end -}}
      {{- with $persistenceValues.pullPolicy -}}
        {{- $_ := set $volume.image "pullPolicy" . -}}
      {{- end -}}

    {{- /* nfs persistence type */ -}}
    {{- else if eq $persistenceValues.type "nfs" -}}
      {{- $_ := set $volume "nfs" dict -}}
      {{- $_ := set $volume.nfs "server" (required "server not set" $persistenceValues.server) -}}
      {{- $_ := set $volume.nfs "path" (required "path not set" $persistenceValues.path) -}}

    {{- /* projected persistence type */ -}}
    {{- else if eq $persistenceValues.type "projected" -}}
      {{- $_ := set $volume "projected" dict -}}
      {{- $sources := required (printf "Persistence '%s': Projected volume sources are required. Specify 'persistence.%s.sources' with at least one source." $identifier $identifier) $persistenceValues.sources -}}
      {{- $_ := set $volume.projected "sources" (include "bjw-s.common.lib.common.renderString" (dict "value" (toYaml $sources) "rootContext" $rootContext) | fromYamlArray) -}}
      {{- with $persistenceValues.defaultMode -}}
        {{- $_ := set $volume.projected "defaultMode" . -}}
      {{- end -}}
      {{- if ge ($rootContext.Capabilities.KubeVersion.Minor | int) 38 -}}
        {{- if hasKey $persistenceValues "defaultUser" -}}
          {{- $_ := set $volume.projected "defaultUser" $persistenceValues.defaultUser -}}
        {{- end -}}
      {{- end -}}
      {{- $_ := set $volume.projected "sources" (include "bjw-s.common.lib.pod.field.atomicWriteUserFields.sources" (dict "rootContext" $rootContext "sources" $volume.projected.sources "identifier" $identifier) | fromYamlArray) -}}

    {{- /* custom persistence type */ -}}
    {{- else if eq $persistenceValues.type "custom" -}}
      {{- $volume = $persistenceValues.volumeSpec -}}
      {{- $_ := set $volume "name" $identifier -}}

    {{- /* Fail otherwise */ -}}
    {{- else -}}
      {{- fail (printf "Not a valid persistence.type (%s)" $persistenceValues.type) -}}
    {{- end -}}

    {{- $volumes = append $volumes $volume -}}
  {{- end -}}

  {{- if not (empty $volumes) -}}
    {{- $volumes | toYaml -}}
  {{- end -}}
{{- end -}}

{{/*
Validate container values
*/}}
{{- define "bjw-s.common.lib.container.validate" -}}
  {{- $rootContext := .rootContext -}}
  {{- $controllerObject := .controllerObject -}}
  {{- $containerObject := .containerObject -}}

  {{- if and (ge ($rootContext.Capabilities.KubeVersion.Minor | int) 38) $containerObject.stopSignal -}}
    {{- $os := include "bjw-s.common.lib.pod.getOption" (dict "ctx" . "option" "os") | fromYaml -}}
    {{- if not (has $os.name (list "linux" "windows")) -}}
      {{- fail (printf "Container '%s': A stop signal requires a Pod OS. Set 'controllers.%s.pod.os.name' to linux or windows." $containerObject.identifier $controllerObject.identifier) -}}
    {{- end -}}
    {{- if and (eq $os.name "windows") (not (has ($containerObject.stopSignal | trim) (list "SIGTERM" "SIGKILL"))) -}}
      {{- fail (printf "Container '%s': Windows only supports SIGTERM and SIGKILL as stop signals. Set stopSignal to one of these values." $containerObject.identifier) -}}
    {{- end -}}
  {{- end -}}

  {{- if or (empty $containerObject.image) (not (kindIs "map" $containerObject.image)) -}}
    {{- fail (printf "Container '%s': Image must be a dictionary with repository and tag fields. Define the image properly under 'controllers.%s.containers.%s.image'." $containerObject.identifier $controllerObject.identifier $containerObject.identifier) }}
  {{- end -}}

  {{- if empty (dig "image" "repository" nil $containerObject) -}}
    {{- fail (printf "Container '%s': Image repository is required. Specify the repository under 'controllers.%s.containers.%s.image.repository'." $containerObject.identifier $controllerObject.identifier $containerObject.identifier) }}
  {{- end -}}

  {{- if and (empty (dig "image" "tag" nil $containerObject)) (empty (dig "image" "digest" nil $containerObject)) -}}
    {{- fail (printf "Container '%s': Either image tag or digest is required. Specify a tag or digest under 'controllers.%s.containers.%s.image'." $containerObject.identifier $controllerObject.identifier $containerObject.identifier) }}
  {{- end -}}
{{- end -}}

{{- define "argo-workflow-templates.labels" -}}
helm.sh/chart: {{ .Chart.Name }}-{{ .Chart.Version | replace "+" "_" }}
app.kubernetes.io/name: {{ .Chart.Name }}
app.kubernetes.io/instance: {{ .Release.Name }}
app.kubernetes.io/managed-by: {{ .Release.Service }}
{{- end }}

{{- define "argo-workflow-templates.releaseServiceParameters" }}
      - name: include-all-services
        value: "false"
        enum:
          - "false"
          - "true"
        description: Include every service in this workflow run.
{{- range .Values.release.services }}
      - name: include-{{ . }}
        value: "false"
        enum:
          - "false"
          - "true"
        description: Include {{ . }} in this workflow run.
{{- end }}
{{- end }}

{{- define "argo-workflow-templates.releaseServiceEnv" }}
          - name: INCLUDE_ALL_SERVICES
            value: {{ "{{workflow.parameters.include-all-services}}" | quote }}
{{- range .Values.release.services }}
          - name: INCLUDE_{{ . | upper | replace "-" "_" }}
            value: {{ printf "{{workflow.parameters.include-%s}}" . | quote }}
{{- end }}
{{- end }}

{{- define "argo-workflow-templates.releaseServiceCatalog" -}}
{{- .Values.release.services | toJson -}}
{{- end }}

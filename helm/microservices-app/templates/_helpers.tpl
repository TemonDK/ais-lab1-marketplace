{{- define "app.fullname" -}}
{{- printf "%s%s" .Release.Name (.Values.nameOverride | default "") | trunc 40 | trimSuffix "-" -}}
{{- end -}}
{{- define "app.labels" -}}
app.kubernetes.io/part-of: {{ include "app.fullname" . }}
app.kubernetes.io/managed-by: {{ .Release.Service }}
{{- end -}}

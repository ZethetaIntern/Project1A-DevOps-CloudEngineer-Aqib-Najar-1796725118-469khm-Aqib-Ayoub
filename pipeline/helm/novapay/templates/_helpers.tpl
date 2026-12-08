{{- define "novapay.name" -}}{{ .Values.nameOverride | default .Chart.Name }}{{- end -}}
{{- define "novapay.image" -}}
{{- if .Values.image.digest -}}{{ .Values.image.repository }}@{{ .Values.image.digest }}{{- else -}}{{ .Values.image.repository }}:{{ .Values.image.tag }}{{- end -}}
{{- end -}}

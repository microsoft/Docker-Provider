{{/* vim: set filetype=mustache: */}}
{{/*
Expand the name of the chart.
*/}}
{{- define "azuremonitor-containers-geneva.name" -}}
{{- default .Chart.Name .Values.nameOverride | trunc 63 | trimSuffix "-" -}}
{{- end -}}

{{/*
Create a default fully qualified app name.
We truncate at 63 chars because some Kubernetes name fields are limited to this (by the DNS naming spec).
If release name contains chart name it will be used as a full name.
*/}}
{{- define "azuremonitor-containers-geneva.fullname" -}}
{{- if .Values.fullnameOverride -}}
{{- .Values.fullnameOverride | trunc 63 | trimSuffix "-" -}}
{{- else -}}
{{- $name := default .Chart.Name .Values.nameOverride -}}
{{- if contains $name .Release.Name -}}
{{- .Release.Name | trunc 63 | trimSuffix "-" -}}
{{- else -}}
{{- printf "%s-%s" .Release.Name $name | trunc 63 | trimSuffix "-" -}}
{{- end -}}
{{- end -}}
{{- end -}}

{{/*
Create chart name and version as used by the chart label.
*/}}
{{- define "azuremonitor-containers-geneva.chart" -}}
{{- printf "%s-%s" .Chart.Name .Chart.Version | replace "+" "_" | trunc 63 | trimSuffix "-" -}}
{{- end -}}

{{/* Quoted "repo:tag" image reference. Usage: include "amalogs.imageRef" (list $repo $tag) */}}
{{- define "amalogs.imageRef" -}}
{{- $ref := printf "%s:%s" (index . 0) (index . 1) -}}
{{- if not (regexMatch "^[A-Za-z0-9._:/@-]+$" $ref) -}}
{{- fail (printf "invalid container image reference %q" $ref) -}}
{{- end -}}
{{- $ref | quote -}}
{{- end -}}

{{/* Whole number rendered unquoted, for integer fields such as replica counts. */}}
{{- define "amalogs.int" -}}
{{- $s := toString . -}}
{{- if kindIs "float64" . -}}
{{- if eq (float64 (int64 .)) . -}}
{{- $s = toString (int64 .) -}}
{{- end -}}
{{- end -}}
{{- if not (regexMatch "^-?[0-9]+$" $s) -}}
{{- fail (printf "invalid integer value %q" $s) -}}
{{- end -}}
{{- $s -}}
{{- end -}}

{{/* Port number (1-65535) rendered unquoted. */}}
{{- define "amalogs.port" -}}
{{- $s := include "amalogs.int" . -}}
{{- $n := atoi $s -}}
{{- if or (lt $n 1) (gt $n 65535) -}}
{{- fail (printf "invalid port value %q" $s) -}}
{{- end -}}
{{- $s -}}
{{- end -}}

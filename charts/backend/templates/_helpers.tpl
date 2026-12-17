{{/*
Create a resource name with prefix
*/}}
{{- define "zymtrace.resourceName" -}}
{{- $ctx := index . 0 -}}
{{- $name := index . 1 -}}
{{- printf "%s-%s" $ctx.Values.global.namePrefix $name | trunc 63 | trimSuffix "-" }}
{{- end }}


{{/*
Get component name from chart
*/}}
{{- define "zymtrace.componentName" -}}
{{- .Chart.Name -}}
{{- end }}

{{/*
Common labels
*/}}
{{- define "zymtrace.labels" -}}
component: {{ include "zymtrace.componentName" . }}
provider: zystem
managed-by: helm
chart-version: {{ .Chart.Version }} 
{{- end }}

{{/*
Selector labels
*/}}
{{- define "zymtrace.selectorLabels" -}}
component: {{ include "zymtrace.componentName" . }}
app: {{ include "zymtrace.resourceName" (list $ .) }}
{{- end }}

{{/*
  Determine if registry pull secret should be used
*/}}
{{- define "zymtrace.useRegistrySecret" -}}
{{- if or (not (hasKey .Values.global.registry "requirePullSecret")) (eq .Values.global.registry.requirePullSecret true) -}}
true
{{- end -}}
{{- end }}

{{/*
Image pull secrets helper
*/}}
{{- define "zymtrace.imagePullSecrets" -}}
{{- if include "zymtrace.useRegistrySecret" . }}
imagePullSecrets:
  - name: {{ include "zymtrace.resourceName" (list . "registry-cred") }}
{{- end }}
{{- end }}

{{/*
Gateway environment configuration (includes gateway-specific ConfigMap)
*/}}
{{- define "zymtrace.gatewayEnvConfig" -}}
envFrom:
  - configMapRef:
      name: {{ include "zymtrace.resourceName" (list . "gateway-config") }}
  - configMapRef:
      name: {{ include "zymtrace.resourceName" (list . "config") }}
{{- end }}

{{/*
ClickHouse database environment configuration  
*/}}
{{- define "zymtrace.clickhouseEnvConfig" -}}
envFrom:
  - configMapRef:
      name: {{ include "zymtrace.resourceName" (list . "config") }}
  - secretRef:
      name: {{ include "zymtrace.resourceName" (list . "clickhouse-secrets") }}
{{- end }}

{{/*
PostgreSQL database environment configuration  
*/}}
{{- define "zymtrace.postgresEnvConfig" -}}
envFrom:
  - configMapRef:
      name: {{ include "zymtrace.resourceName" (list . "config") }}
  - secretRef:
      name: {{ include "zymtrace.resourceName" (list . "postgres-secrets") }}
{{- end }}

{{/*
MinIO database environment configuration  
*/}}
{{- define "zymtrace.minioEnvConfig" -}}
envFrom:
  - configMapRef:
      name: {{ include "zymtrace.resourceName" (list . "config") }}
  - secretRef:
      name: {{ include "zymtrace.resourceName" (list . "minio-secrets") }}
{{- end }}

{{/*
Emit env list items for values sourced from external existing Secrets.
Emits only the list items (no "env:" key) so callers can embed them
inside their own env: block with correct indentation via "indent 2".
Used when licenseKeySecretName or privateKey/publicKeySecretName are set.
*/}}
{{- define "zymtrace.externalSecretEnvItems" -}}
{{- $root := index . 0 -}}
{{- $service := index . 1 -}}
{{- $keys := $root.Values.auth.validation.keys -}}
{{- if and $root.Values.auth.admin.passwordSecretName (ne $root.Values.auth.type "none") }}
- name: IDENTITY__AUTH__ADMIN__PASSWORD
  valueFrom:
    secretKeyRef:
      name: {{ $root.Values.auth.admin.passwordSecretName }}
      key: {{ default "admin-password" $root.Values.auth.admin.passwordSecretKey }}
{{- end }}
{{- if and (eq $root.Values.auth.type "oidc") $root.Values.auth.oidc.provider.clientSecretSecretName }}
- name: IDENTITY__AUTH__OIDC__CLIENT_SECRET
  valueFrom:
    secretKeyRef:
      name: {{ $root.Values.auth.oidc.provider.clientSecretSecretName }}
      key: {{ default "oidc-client-secret" $root.Values.auth.oidc.provider.clientSecretSecretKey }}
{{- end }}
{{- if $root.Values.global.licenseKeySecretName }}
- name: WEB__LICENSE__KEY
  valueFrom:
    secretKeyRef:
      name: {{ $root.Values.global.licenseKeySecretName }}
      key: {{ default "license-key" $root.Values.global.licenseKeySecretKey }}
- name: INGEST__LICENSE__KEY
  valueFrom:
    secretKeyRef:
      name: {{ $root.Values.global.licenseKeySecretName }}
      key: {{ default "license-key" $root.Values.global.licenseKeySecretKey }}
{{- end }}
{{- if $keys.privateKeySecretName }}
- name: IDENTITY__AUTH__TOKEN__PRIVATE_KEY__CONTENT
  valueFrom:
    secretKeyRef:
      name: {{ $keys.privateKeySecretName }}
      key: {{ default "private-key" $keys.privateKeySecretKey }}
{{- end }}
{{- if $keys.publicKeySecretName }}
- name: IDENTITY__AUTH__TOKEN__PUBLIC_KEY__CONTENT
  valueFrom:
    secretKeyRef:
      name: {{ $keys.publicKeySecretName }}
      key: {{ default "public-key" $keys.publicKeySecretKey }}
- name: WEB__AUTH__VALIDATION__PUBLIC_KEY__CONTENT
  valueFrom:
    secretKeyRef:
      name: {{ $keys.publicKeySecretName }}
      key: {{ default "public-key" $keys.publicKeySecretKey }}
{{- end }}
{{- if and (eq $root.Values.clickhouse.mode "use_existing") $root.Values.clickhouse.use_existing.passwordSecretName }}
{{- $chSecret := $root.Values.clickhouse.use_existing.passwordSecretName }}
{{- $chKey := default "password" $root.Values.clickhouse.use_existing.passwordSecretKey }}
- name: INGEST__CLICKHOUSE__PASSWORD
  valueFrom:
    secretKeyRef:
      name: {{ $chSecret }}
      key: {{ $chKey }}
- name: INGEST__METRICS__CLICKHOUSE__PASSWORD
  valueFrom:
    secretKeyRef:
      name: {{ $chSecret }}
      key: {{ $chKey }}
- name: WEB__CLICKHOUSE__PASSWORD
  valueFrom:
    secretKeyRef:
      name: {{ $chSecret }}
      key: {{ $chKey }}
- name: WEB__METRICS__CLICKHOUSE__PASSWORD
  valueFrom:
    secretKeyRef:
      name: {{ $chSecret }}
      key: {{ $chKey }}
- name: WORKER__CLICKHOUSE__PASSWORD
  valueFrom:
    secretKeyRef:
      name: {{ $chSecret }}
      key: {{ $chKey }}
{{- end }}
{{- if and (eq $root.Values.nats.mode "use_existing") $root.Values.nats.use_existing.passwordSecretName }}
{{- $natsSecret := $root.Values.nats.use_existing.passwordSecretName }}
{{- $natsKey := default "password" $root.Values.nats.use_existing.passwordSecretKey }}
- name: INGEST__NATS__PASSWORD
  valueFrom:
    secretKeyRef:
      name: {{ $natsSecret }}
      key: {{ $natsKey }}
- name: WORKER__NATS__PASSWORD
  valueFrom:
    secretKeyRef:
      name: {{ $natsSecret }}
      key: {{ $natsKey }}
{{- end }}
{{- if and (eq $root.Values.postgres.mode "use_existing") $root.Values.postgres.use_existing.passwordSecretName }}
{{- $pgSecret := $root.Values.postgres.use_existing.passwordSecretName }}
{{- $pgKey := default "password" $root.Values.postgres.use_existing.passwordSecretKey }}
- name: IDENTITY__POSTGRES__PASSWORD
  valueFrom:
    secretKeyRef:
      name: {{ $pgSecret }}
      key: {{ $pgKey }}
- name: SYMDB__POSTGRES__PASSWORD
  valueFrom:
    secretKeyRef:
      name: {{ $pgSecret }}
      key: {{ $pgKey }}
- name: WEB__POSTGRES__PASSWORD
  valueFrom:
    secretKeyRef:
      name: {{ $pgSecret }}
      key: {{ $pgKey }}
- name: WORKER__POSTGRES__PASSWORD
  valueFrom:
    secretKeyRef:
      name: {{ $pgSecret }}
      key: {{ $pgKey }}
{{- end }}
{{- if eq $root.Values.storage.mode "use_existing" }}
{{- $st := $root.Values.storage.use_existing }}
{{- if eq $st.type "minio" }}
{{- if $st.minio.userSecretName }}
- name: SYMDB__SYMBOL_BUCKET__AWS_ACCESS_KEY_ID
  valueFrom:
    secretKeyRef:
      name: {{ $st.minio.userSecretName }}
      key: {{ default "user" $st.minio.userSecretKey }}
{{- end }}
{{- if $st.minio.passwordSecretName }}
- name: SYMDB__SYMBOL_BUCKET__AWS_SECRET_ACCESS_KEY
  valueFrom:
    secretKeyRef:
      name: {{ $st.minio.passwordSecretName }}
      key: {{ default "password" $st.minio.passwordSecretKey }}
{{- end }}
{{- else if eq $st.type "s3" }}
{{- if and $st.s3.accessKeySecretName (not $st.s3.useIAM) }}
- name: SYMDB__SYMBOL_BUCKET__AWS_ACCESS_KEY_ID
  valueFrom:
    secretKeyRef:
      name: {{ $st.s3.accessKeySecretName }}
      key: {{ default "access-key" $st.s3.accessKeySecretKey }}
{{- end }}
{{- if and $st.s3.secretKeySecretName (not $st.s3.useIAM) }}
- name: SYMDB__SYMBOL_BUCKET__AWS_SECRET_ACCESS_KEY
  valueFrom:
    secretKeyRef:
      name: {{ $st.s3.secretKeySecretName }}
      key: {{ default "secret-key" $st.s3.secretKeySecretKey }}
{{- end }}
{{- else if eq $st.type "gcs" }}
{{- if $st.gcs.accessKeySecretName }}
- name: SYMDB__SYMBOL_BUCKET__AWS_ACCESS_KEY_ID
  valueFrom:
    secretKeyRef:
      name: {{ $st.gcs.accessKeySecretName }}
      key: {{ default "access-key" $st.gcs.accessKeySecretKey }}
{{- end }}
{{- if $st.gcs.secretKeySecretName }}
- name: SYMDB__SYMBOL_BUCKET__AWS_SECRET_ACCESS_KEY
  valueFrom:
    secretKeyRef:
      name: {{ $st.gcs.secretKeySecretName }}
      key: {{ default "secret-key" $st.gcs.secretKeySecretKey }}
{{- end }}
{{- end }}
{{- end }}
{{- if and $root.Values.aiAssistant.enabled (eq $service "web") }}
{{- $ai := $root.Values.aiAssistant }}
{{- if $ai.anthropic.apiKeySecretName }}
- name: WEB__ASSISTANT__API_KEYS__ANTHROPIC
  valueFrom:
    secretKeyRef:
      name: {{ $ai.anthropic.apiKeySecretName }}
      key: {{ default "anthropic-api-key" $ai.anthropic.apiKeySecretKey }}
{{- end }}
{{- if $ai.gemini.apiKeySecretName }}
- name: WEB__ASSISTANT__API_KEYS__GEMINI
  valueFrom:
    secretKeyRef:
      name: {{ $ai.gemini.apiKeySecretName }}
      key: {{ default "gemini-api-key" $ai.gemini.apiKeySecretKey }}
{{- end }}
{{- if $ai.openai.apiKeySecretName }}
- name: WEB__ASSISTANT__API_KEYS__OPENAI
  valueFrom:
    secretKeyRef:
      name: {{ $ai.openai.apiKeySecretName }}
      key: {{ default "openai-api-key" $ai.openai.apiKeySecretKey }}
{{- end }}
{{- if $ai.customLLM.apiKeySecretName }}
- name: WEB__ASSISTANT__CUSTOM_LLM__API_KEY
  valueFrom:
    secretKeyRef:
      name: {{ $ai.customLLM.apiKeySecretName }}
      key: {{ default "custom-llm-api-key" $ai.customLLM.apiKeySecretKey }}
{{- end }}
{{- end }}
{{- end }}

{{/*
Env list items for the migrate container's skip switches. Emits only the list
items (no "env:" key); callers pass them to zymtrace.serviceEnvConfig so they
share its single env: list. A second env: key on the same container would
replace the first one and drop the secret-sourced variables.
*/}}
{{- define "zymtrace.migrateEnvItems" -}}
{{- if .Values.global.skipPostgresMigration }}
- name: SKIP_PSQL_MIGRATE
  value: "true"
{{- end }}
{{- if .Values.global.skipClickHouseMigration }}
- name: SKIP_CH_MIGRATE
  value: "true"
{{- end }}
{{- if .Values.global.skipClickHouseRetention }}
- name: INGEST__APPLY_RETENTION
  value: "false"
{{- end }}
{{- end }}

{{/*
Service environment configuration with individual service environment variables.
An optional third argument holds extra env list items (no "env:" key) for the
same env: list, e.g. (list $ "migrate" (include "zymtrace.migrateEnvItems" $)).
*/}}
{{- define "zymtrace.serviceEnvConfig" -}}
{{- $root := index . 0 -}}
{{- $service := index . 1 -}}
{{- $extraEnvItems := "" -}}
{{- if gt (len .) 2 -}}
{{- $extraEnvItems = index . 2 | trim -}}
{{- end -}}
{{- $serviceConfig := index $root.Values.services $service -}}
envFrom:
  - configMapRef:
      name: {{ include "zymtrace.resourceName" (list $root "config") }}
  - configMapRef:
      name: {{ include "zymtrace.resourceName" (list $root "auth-config") }}
  - secretRef:
      name: {{ include "zymtrace.resourceName" (list $root "auth-secrets") }}
{{- if or (eq $service "ingest") (eq $service "web") (eq $service "worker") }}
  - secretRef:
      name: {{ include "zymtrace.resourceName" (list $root "clickhouse-secrets") }}
{{- end }}
{{- if or (eq $service "ingest") (eq $service "worker") }}
  - secretRef:
      name: {{ include "zymtrace.resourceName" (list $root "nats-secrets") }}
{{- end }}
{{- if and (eq $service "web") $root.Values.aiAssistant.enabled }}
  - secretRef:
      name: {{ include "zymtrace.resourceName" (list $root "ai-assistant-secrets") }}
{{- end }}
{{- if or (eq $service "identity") (eq $service "symdb") (eq $service "web") (eq $service "worker") }}
  - secretRef:
      name: {{ include "zymtrace.resourceName" (list $root "postgres-secrets") }}
{{- end }}
{{- if eq $service "migrate" }}
  - secretRef:
      name: {{ include "zymtrace.resourceName" (list $root "clickhouse-secrets") }}
  - secretRef:
      name: {{ include "zymtrace.resourceName" (list $root "postgres-secrets") }}
  - secretRef:
      name: {{ include "zymtrace.resourceName" (list $root "storage-secrets") }}
  - secretRef:
      name: {{ include "zymtrace.resourceName" (list $root "nats-secrets") }}
{{- end }}
{{- if eq $service "symdb" }}
  - secretRef:
      name: {{ include "zymtrace.resourceName" (list $root "storage-secrets") }}
{{- if $root.Values.globalSymbolization.enabled }}
  - secretRef:
      name: {{ include "zymtrace.resourceName" (list $root "global-symbolization-secrets") }}
{{- end }}
{{- end }}
{{- $externalEnvItems := include "zymtrace.externalSecretEnvItems" (list $root $service) | trim -}}
{{- if or $serviceConfig.env $externalEnvItems $extraEnvItems }}
env:
{{- range $key, $value := $serviceConfig.env }}
  - name: {{ $key }}
    value: {{ $value | quote }}
{{- end }}
{{- if $externalEnvItems }}
{{ $externalEnvItems | indent 2 }}
{{- end }}
{{- if $extraEnvItems }}
{{ $extraEnvItems | indent 2 }}
{{- end }}
{{- end }}
{{- end }}

{{/*
Gateway environment configuration with individual service environment variables
*/}}
{{- define "zymtrace.gatewayServiceEnvConfig" -}}
{{- $root := index . 0 -}}
{{- $service := index . 1 -}}
{{- $serviceConfig := index $root.Values.services $service -}}
envFrom:
  - configMapRef:
      name: {{ include "zymtrace.resourceName" (list $root "gateway-config") }}
  - configMapRef:
      name: {{ include "zymtrace.resourceName" (list $root "config") }}
  - secretRef:
      name: {{ include "zymtrace.resourceName" (list $root "auth-secrets") }}
{{- $externalEnvItems := include "zymtrace.externalSecretEnvItems" (list $root $service) | trim -}}
{{- if or $serviceConfig.env $externalEnvItems }}
env:
{{- range $key, $value := $serviceConfig.env }}
  - name: {{ $key }}
    value: {{ $value | quote }}
{{- end }}
{{- if $externalEnvItems }}
{{ $externalEnvItems | indent 2 }}
{{- end }}
{{- end }}
{{- end }}

{{/* Return the appropriate zymtrace image registry with trailing slash, or empty if not specified */}}
{{- define "zymtrace.imageRegistry" -}}
{{- if .Values.global.appImageRegistry -}}
{{- printf "%s/" .Values.global.appImageRegistry -}}
{{- else if .Values.global.imageRegistry -}}
{{- printf "%s/" .Values.global.imageRegistry -}}
{{- end -}}
{{- end }}

{{/* Return the appropriate repository name based on requirePullSecret, inserting -pub- in the middle when not requiring pull secret */}}
{{- define "zymtrace.repositoryName" -}}
{{- $root := index . 0 -}}
{{- $service := index . 1 -}}
{{- $serviceConfig := index $root.Values.services $service -}}
{{- if eq $root.Values.global.registry.requirePullSecret false -}}
{{- if hasPrefix "zymtrace-" $serviceConfig.image.repository -}}
{{- printf "zymtrace-pub-%s" (trimPrefix "zymtrace-" $serviceConfig.image.repository) -}}
{{- else -}}
{{- printf "zymtrace-pub-%s" $serviceConfig.image.repository -}}
{{- end -}}
{{- else -}}
{{- $serviceConfig.image.repository -}}
{{- end -}}
{{- end -}}


{{/* Return the appropriate database image registry with trailing slash, or empty if not specified */}}
{{- define "database.imageRegistry" -}}
{{- if .Values.global.dbImageRegistry -}}
{{- printf "%s/" .Values.global.dbImageRegistry -}}
{{- else if .Values.global.imageRegistry -}}
{{- printf "%s/" .Values.global.imageRegistry -}}
{{- end -}}
{{- end }}

{{/*
Return image tag version. Precedence is: 1) service tag 2. Common service tag. 3 Chart.AppVersion
*/}}
{{- define "zymtrace.serviceTag" -}}
{{- $root := index . 0 -}}
{{- $service := index . 1 -}}
{{- $serviceConfig := index $root.Values.services $service -}}
{{- $serviceConfig.image.tag | default $root.Values.services.common.imageTag | default $root.Chart.AppVersion -}}
{{- end }}

{{/* Node Selector configuration for services */}}
{{- define "zymtrace.nodeSelector" -}}
{{- $root := index . 0 -}}
{{- $service := index . 1 -}}
{{- $serviceConfig := index $root.Values.services $service -}}
{{- $commonNodeSelector := $root.Values.services.common.nodeSelector -}}
{{- $serviceNodeSelector := $serviceConfig.nodeSelector -}}
{{- if or $serviceNodeSelector $commonNodeSelector }}
nodeSelector:
  {{- if $serviceNodeSelector }}
  {{- toYaml $serviceNodeSelector | nindent 2 }}
  {{- else if $commonNodeSelector }}
  {{- toYaml $commonNodeSelector | nindent 2 }}
  {{- end }}
{{- end }}
{{- end }}

{{/* Tolerations configuration for services */}}
{{- define "zymtrace.tolerations" -}}
{{- $root := index . 0 -}}
{{- $service := index . 1 -}}
{{- $serviceConfig := index $root.Values.services $service -}}
{{- $commonTolerations := $root.Values.services.common.tolerations -}}
{{- $serviceTolerations := $serviceConfig.tolerations -}}
{{- if or $serviceTolerations $commonTolerations }}
tolerations:
  {{- if $serviceTolerations }}
  {{- toYaml $serviceTolerations | nindent 2 }}
  {{- else if $commonTolerations }}
  {{- toYaml $commonTolerations | nindent 2 }}
  {{- end }}
{{- end }}
{{- end }}

{{/* Node Selector configuration for databases */}}
{{- define "zymtrace.dbNodeSelector" -}}
{{- $component := index . 0 -}}
{{- $root := index . 1 -}}
{{- if hasKey (index $root.Values $component) "nodeSelector" }}
nodeSelector:
  {{- toYaml (index $root.Values $component "nodeSelector") | nindent 2 }}
{{- end }}
{{- end }}

{{/* Tolerations configuration for databases */}}
{{- define "zymtrace.dbTolerations" -}}
{{- $component := index . 0 -}}
{{- $root := index . 1 -}}
{{- if hasKey (index $root.Values $component) "tolerations" }}
tolerations:
  {{- toYaml (index $root.Values $component "tolerations") | nindent 2 }}
{{- end }}
{{- end }}

{{/* Get database tolerations as a value, not inside a "tolerations:" key */}}
{{- define "zymtrace.dbTolerationsValue" -}}
{{- $component := index . 0 -}}
{{- $root := index . 1 -}}
{{- if hasKey (index $root.Values $component) "tolerations" -}}
{{- toYaml (index $root.Values $component "tolerations") -}}
{{- end -}}
{{- end -}}

{{/*
Common resource configuration helper.
*/}}
{{- define "zymtrace.resourceConfig" -}}
{{- $root := index . 0 -}}
{{- $component := index . 1 -}}
resources:
{{- with (index $root.Values $component).create.resources }}
  {{- toYaml . | nindent 2 }}
{{- end }}
{{- end }}

{{/*
Storage configuration helper
*/}}
{{- define "zymtrace.storage" -}}
{{- $root := index . 0 -}}
{{- $component := index . 1 -}}
{{- /* "minio" is a sub-key of "storage" in values, so map the component name to the correct config key. */}}
{{- $configKey := ternary "storage" $component (eq $component "minio") -}}
{{- $config := index $root.Values $configKey -}}
{{- if eq $config.mode "create" -}}
{{- with $config.create.storage -}}
{{- /*
  catch a common upgrade trap: a user sets existing_pvc.pvcName but forgets
  to also change storage.type to "existing_pvc". With --reuse-values the type stays
  "persistent" and the pvcName is silently ignored, leaving the pod bound to the
  old auto-provisioned PVC. Fail loudly here instead.
*/}}
{{- if and (ne .type "existing_pvc") (ne .existing_pvc.pvcName "") }}
{{- fail (printf "storage.existing_pvc.pvcName is set to %q but storage.type is %q — you must also set storage.type: \"existing_pvc\" for the PVC name to take effect. With --reuse-values the old type is preserved; pass --set <component>.create.storage.type=existing_pvc explicitly." .existing_pvc.pvcName .type) }}
{{- end }}
{{- if eq .type "persistent" }}
{{- /* A new PVC named after the component is created by pvcs.yaml when type is "persistent". */}}
persistentVolumeClaim:
  claimName: {{ include "zymtrace.resourceName" (list $root $component) }}
{{- else if eq .type "empty_dir" }}
{{- /* Ephemeral storage — data is lost when the pod is deleted or rescheduled. */}}
emptyDir: {}
{{- else if eq .type "existing_pvc" }}
{{- /* Use a pre-existing PVC. pvcName must be non-empty or Kubernetes will reject the pod spec. */}}
{{- if not .existing_pvc.pvcName }}
{{- fail (printf "storage.type is \"existing_pvc\" but storage.existing_pvc.pvcName is empty — provide the name of the PVC to attach.") }}
{{- end }}
persistentVolumeClaim:
  claimName: {{ .existing_pvc.pvcName }}
{{- else }}
{{- fail (printf "unsupported storage.type %q — valid values are \"persistent\", \"empty_dir\", or \"existing_pvc\"" .type) }}
{{- end }}
{{- end }}
{{- end }}
{{- end }}


{{/*
Common environment variables handling with validation
*/}}
{{- define "zymtrace.commonEnvVars" -}}
{{- if .Values.services.common }}
{{- if .Values.services.common.env }}
{{- range $key, $value := .Values.services.common.env }}
{{- if and $key $value }}
{{ $key }}: {{ $value | quote }}
{{- end }}
{{- end }}
{{- end }}
{{- end }}
{{- end }}

{{/* Validate mode for components */}}
{{- define "zymtrace.validateMode" -}}
{{- $component := index . 0 -}}
{{- $mode := index . 1 -}}
{{- if eq $component "postgres" -}}
{{- if not (or (eq $mode "create") (eq $mode "use_existing") (eq $mode "aws_aurora") (eq $mode "gcp_cloudsql")) -}}
{{- fail (printf "Invalid mode '%s' for component '%s'. Allowed values are 'create', 'use_existing', 'aws_aurora', or 'gcp_cloudsql'" $mode $component) -}}
{{- end -}}
{{- else -}}
# For other components, only allow 2 modes
{{- if not (or (eq $mode "create") (eq $mode "use_existing")) -}}
{{- fail (printf "Invalid mode '%s' for component '%s'. Allowed values are 'create' or 'use_existing'" $mode $component) -}}
{{- end -}}
{{- end -}}
{{- end }}

{{/* Validate endpoint starts with http:// or https:// */}}
{{- define "zymtrace.validateEndpoint" -}}
{{- $endpoint := index . 0 -}}
{{- if not (or (hasPrefix "http://" $endpoint) (hasPrefix "https://" $endpoint)) -}}
{{- fail (printf "Invalid endpoint '%s'. Must start with http:// or https://" $endpoint) -}}
{{- end -}}
{{- end -}}

{{/* Get the effective auth type, handling backward compatibility */}}
{{- define "zymtrace.authType" -}}
{{- $authType := .Values.auth.type -}}
{{- /* Handle backward compatibility: check for old auth.basic.enabled flag */ -}}
{{- if hasKey .Values.auth "basic" -}}
{{- if hasKey .Values.auth.basic "enabled" -}}
{{- if .Values.auth.basic.enabled -}}
{{- $authType = "basic" -}}
{{- end -}}
{{- end -}}
{{- end -}}
{{- $authType -}}
{{- end -}}

{{/* Validate auth type is one of the allowed values */}}
{{- define "zymtrace.validateAuthType" -}}
{{- $authType := include "zymtrace.authType" . -}}
{{- if not (or (eq $authType "basic") (eq $authType "oidc") (eq $authType "local") (eq $authType "none")) -}}
{{- fail (printf "Invalid auth.type '%s'. Allowed values are 'basic', 'oidc', or 'none'" $authType) -}}
{{- end -}}

{{- /* Warn about deprecated auth.basic.enabled */ -}}
{{- if and (hasKey .Values "auth") (hasKey .Values.auth "basic") (hasKey .Values.auth.basic "enabled") -}}
{{- printf "# ⚠️  WARNING: auth.basic.enabled is DEPRECATED and will be removed in a future version.\n" -}}
{{- printf "#     Please migrate to auth.type in your values.yaml:\n" -}}
{{- printf "#\n" -}}
{{- printf "#     Migration:\n" -}}
{{- printf "#       OLD: auth.basic.enabled: true\n" -}}
{{- printf "#       NEW: auth.type: \"basic\"\n" -}}
{{- printf "#\n" -}}
{{- printf "#       OLD: auth.basic.enabled: false\n" -}}
{{- printf "#       NEW: auth.type: \"none\"  # or \"oidc\" if using OIDC\n" -}}
{{- end -}}
{{- end -}}


{{/* Validate basic auth credentials are provided when basic auth is enabled */}}
{{- define "zymtrace.validateBasicAuth" -}}
{{- $authType := include "zymtrace.authType" . -}}
{{- if eq $authType "basic" -}}
{{- if or (eq .Values.auth.basic.username "") (eq .Values.auth.basic.password "") -}}
{{- fail "Basic authentication is enabled (auth.type=basic) but username or password is empty. Please provide both auth.basic.username and auth.basic.password in the values.yaml or via --set." -}}
{{- end -}}
{{- end -}}
{{- end -}}

{{/* Check if metrics-server is available in the cluster */}}
{{- define "zymtrace.metricsServerAvailable" -}}
{{- if not .Values.global.skipCapabilityCheck -}}
{{- $result := (lookup "apiregistration.k8s.io/v1" "APIService" "" "v1beta1.metrics.k8s.io") -}}
{{- if not $result -}}
{{- end -}}
{{- end -}}
{{- end -}}

{{/* Affinity configuration for services */}}
{{- define "zymtrace.affinity" -}}
{{- $root := index . 0 -}}
{{- $service := index . 1 -}}
{{- $serviceConfig := index $root.Values.services $service -}}
{{- $commonAffinity := $root.Values.services.common.affinity -}}
{{- $serviceAffinity := $serviceConfig.affinity -}}
{{- if or $serviceAffinity $commonAffinity }}
affinity:
  {{- if $serviceAffinity }}
  {{- toYaml $serviceAffinity | nindent 2 }}
  {{- else if $commonAffinity }}
  {{- toYaml $commonAffinity | nindent 2 }}
  {{- end }}
{{- end }}
{{- end }}

{{/* Affinity configuration for databases */}}
{{- define "zymtrace.dbAffinity" -}}
{{- $component := index . 0 -}}
{{- $root := index . 1 -}}
{{- if hasKey (index $root.Values $component) "affinity" }}
affinity:
  {{- toYaml (index $root.Values $component "affinity") | nindent 2 }}
{{- end }}
{{- end }}

{{/* Check if liveness probe is enabled for a service */}}
{{- define "zymtrace.livenessProbeEnabled" -}}
{{- $root := index . 0 -}}
{{- $service := index . 1 -}}
{{- $serviceConfig := index $root.Values.services $service -}}
{{- $serviceLiveness := $root.Values.services.healthProbes.liveness -}}
{{- if hasKey $serviceConfig "healthProbes" -}}
{{- if and $serviceConfig.healthProbes (kindIs "map" $serviceConfig.healthProbes) -}}
{{- if hasKey $serviceConfig.healthProbes "liveness" -}}
{{- $serviceLiveness = $serviceConfig.healthProbes.liveness -}}
{{- end -}}
{{- end -}}
{{- end -}}
{{- if $serviceLiveness -}}true{{- end -}}
{{- end }}

{{/* Check if readiness probe is enabled for a service */}}
{{- define "zymtrace.readinessProbeEnabled" -}}
{{- $root := index . 0 -}}
{{- $service := index . 1 -}}
{{- $serviceConfig := index $root.Values.services $service -}}
{{- $serviceReadiness := $root.Values.services.healthProbes.readiness -}}
{{- if hasKey $serviceConfig "healthProbes" -}}
{{- if and $serviceConfig.healthProbes (kindIs "map" $serviceConfig.healthProbes) -}}
{{- if hasKey $serviceConfig.healthProbes "readiness" -}}
{{- $serviceReadiness = $serviceConfig.healthProbes.readiness -}}
{{- end -}}
{{- end -}}
{{- end -}}
{{- if $serviceReadiness -}}true{{- end -}}
{{- end }}

{{/*
Check if service migration is needed.
Auto-detects if any existing service has a non-headless ClusterIP that needs migration.
Returns "true" if migration hooks should be enabled.

The logic that finally worked is: 
- If skipCapabilityCheck is true (helm template mode), skip migration
- If migrateServicesToHeadless is explicitly set to false, skip migration
- Otherwise, check if any service exists with a non-None clusterIP
*/}}
{{- define "zymtrace.needsServiceMigration" -}}
{{- $needsMigration := false -}}
{{- /* Skip if capability check is disabled (helm template operations) */ -}}
{{- if .Values.global.skipCapabilityCheck -}}
{{- $needsMigration = false -}}
{{- /* Respect explicit disable of migration */ -}}
{{- else if and (hasKey .Values.global "migrateServicesToHeadless") (eq .Values.global.migrateServicesToHeadless false) -}}
{{- $needsMigration = false -}}
{{- else -}}
{{- /* Check each service for non-headless ClusterIP */ -}}
{{- $services := list "identity" "ingest" "symdb" "ui" "web" -}}
{{- range $svc := $services -}}
{{- $svcName := printf "%s-%s" $.Values.global.namePrefix $svc -}}
{{- $existingSvc := lookup "v1" "Service" $.Release.Namespace $svcName -}}
{{- if $existingSvc -}}
{{- /* Service exists - check if it has a non-None clusterIP */ -}}
{{- if and $existingSvc.spec $existingSvc.spec.clusterIP -}}
{{- if ne $existingSvc.spec.clusterIP "None" -}}
{{- $needsMigration = true -}}
{{- end -}}
{{- end -}}
{{- end -}}
{{- end -}}
{{- end -}}
{{- if $needsMigration -}}true{{- end -}}
{{- end }}

{{/*
We parse a Kubernetes storage quantity (such as 30Gi, 1.5Ti, 500Mi, or raw integer bytes)
into exact int64 bytes using integer math so Helm templates never lose precision to floats.
The argument is (list <values key> <quantity>); the key tells the user which setting to fix.
*/}}
{{- define "zymtrace.parseQuantityBytes" -}}
{{- $key := index . 0 -}}
{{- $raw := index . 1 -}}
{{- $expected := "expected a Kubernetes quantity like 30Gi, 500Mi, 1Ti, or integer bytes" -}}
{{- $str := "" -}}
{{- if kindIs "string" $raw -}}
{{- $str = trim $raw -}}
{{- else if not (kindIs "invalid" $raw) -}}
{{- $str = printf "%.0f" (float64 $raw) -}}
{{- end -}}
{{- if not $str -}}
{{- fail (printf "%s is not set (%s)" $key $expected) -}}
{{- end -}}
{{- if not (regexMatch "^[0-9]+(\\.[0-9]+)?(Ki|Mi|Gi|Ti|Pi|k|M|G|T|P)?$" $str) -}}
{{- fail (printf "%s is %q, which is not a valid quantity (%s)" $key $str $expected) -}}
{{- end -}}
{{- $suffix := regexReplaceAll "^[0-9]+(\\.[0-9]+)?" $str "" -}}
{{- $num := trimSuffix $suffix $str -}}
{{- $parts := splitList "." $num -}}
{{- $wholeStr := regexReplaceAll "^0+" (index $parts 0) "" | default "0" -}}
{{- $units := dict "Ki" 1024 "Mi" 1048576 "Gi" 1073741824 "Ti" 1099511627776 "Pi" 1125899906842624 "k" 1000 "M" 1000000 "G" 1000000000 "T" 1000000000000 "P" 1000000000000000 -}}
{{- $unit := int64 1 -}}
{{- if $suffix -}}
{{- $unit = int64 (index $units $suffix) -}}
{{- end -}}
{{- $bytes := mul (int64 $wholeStr) $unit -}}
{{- if gt (len $parts) 1 -}}
{{- $frac := trunc 3 (index $parts 1) -}}
{{- $fracTrimmed := regexReplaceAll "^0+" $frac "" -}}
{{- if $fracTrimmed -}}
{{- $scale := int64 1 -}}
{{- range until (len $frac) -}}
{{- $scale = mul $scale 10 -}}
{{- end -}}
{{- $bytes = add $bytes (div (mul (int64 $fracTrimmed) $unit) $scale) -}}
{{- end -}}
{{- end -}}
{{- if le $bytes 0 -}}
{{- fail (printf "%s is %q, which must be greater than zero" $key $str) -}}
{{- end -}}
{{- $bytes -}}
{{- end }}

{{/*
DNS names of the NATS servers, separated by spaces.
*/}}
{{- define "zymtrace.natsServerHosts" -}}
{{- /* Each single-replica StatefulSet (<name>-<i>) creates pod <name>-<i>-0 under the headless Service. */ -}}
{{- $name := include "zymtrace.resourceName" (list . "nats") -}}
{{- $headless := include "zymtrace.resourceName" (list . "nats-headless") -}}
{{- $hosts := list -}}
{{- range $i := until (int .Values.nats.create.replicas) -}}
{{- $hosts = append $hosts (printf "%s-%d-0.%s" $name $i $headless) -}}
{{- end -}}
{{- join " " $hosts -}}
{{- end }}

{{/*
Ingest publishes blocks up to 28 MiB, so we raise NATS max_payload above that size
(NATS defaults to 1 MB and rejects larger publishes).
*/}}
{{- define "zymtrace.natsMaxPayload" -}}
32MB
{{- end }}

{{/*
We cap JetStream's per-replica max_file_store at 90% of the NATS replica storage size
so 10% stays free for filesystem metadata, Raft logs, consumer state, and block overhead.
*/}}
{{- define "zymtrace.natsMaxFileStoreBytes" -}}
{{- $storageBytes := int64 (include "zymtrace.parseQuantityBytes" (list "nats.create.storage.size" .Values.nats.create.storage.size)) -}}
{{- div (mul $storageBytes 9) 10 -}}
{{- end }}

{{/*
We set GOMEMLIMIT to 80% of the NATS memory limit so Go collects garbage before the pod reaches
the limit. The other 20% stays free for page cache and socket buffers, which count against the
container limit but not against GOMEMLIMIT. Without a memory limit, we return nothing.
*/}}
{{- define "zymtrace.natsGoMemLimitBytes" -}}
{{- $memoryLimit := dig "limits" "memory" "" (.Values.nats.create.resources | default dict) -}}
{{- if $memoryLimit -}}
{{- $limitBytes := int64 (include "zymtrace.parseQuantityBytes" (list "nats.create.resources.limits.memory" $memoryLimit)) -}}
{{- div (mul $limitBytes 8) 10 -}}
{{- end -}}
{{- end }}

{{/*
We compute per-stream max_bytes across all 112 JetStream streams
(96 event + 16 symbol, matching ingest-conf and worker-conf defaults).
In create mode, we divide one replica's max_file_store by 112 so every replica stays
below max_file_store even if it hosts all streams; when a stream reaches its own limit,
JetStream evicts old messages cleanly, whereas hitting max_file_store rejects publishes.
In use_existing mode, we read nats.use_existing.streamMaxBytes directly.
Both modes require at least 32 MiB. NATS counts the subject, the headers and a record header
against max_bytes, and it acknowledges and then discards a message that does not fit, so the
cap must leave margin above the 28 MiB max ingest block.
*/}}
{{- define "zymtrace.natsStreamMaxBytes" -}}
{{- $numStreams := int64 112 -}}
{{- $minStreamBytes := int64 33554432 -}}
{{- $streamMaxBytes := int64 0 -}}
{{- $key := "" -}}
{{- $value := "" -}}
{{- $minValue := "" -}}
{{- if eq .Values.nats.mode "create" -}}
{{- $key = "nats.create.storage.size" -}}
{{- $value = .Values.nats.create.storage.size -}}
{{- $minValue = "4Gi" -}}
{{- $streamMaxBytes = div (int64 (include "zymtrace.natsMaxFileStoreBytes" .)) $numStreams -}}
{{- else -}}
{{- $key = "nats.use_existing.streamMaxBytes" -}}
{{- $value = .Values.nats.use_existing.streamMaxBytes -}}
{{- $minValue = "32Mi" -}}
{{- $streamMaxBytes = int64 (include "zymtrace.parseQuantityBytes" (list $key $value)) -}}
{{- end -}}
{{- if lt $streamMaxBytes $minStreamBytes -}}
{{- fail (printf "%s (%v) gives each of the %d streams %d bytes, below the 32 MiB (%d bytes) needed to keep one max-size ingest block; set %s to at least %s" $key $value $numStreams $streamMaxBytes $minStreamBytes $key $minValue) -}}
{{- end -}}
{{- $streamMaxBytes -}}
{{- end }}

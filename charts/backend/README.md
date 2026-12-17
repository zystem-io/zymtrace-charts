#  Zymtrace Backend Chart
![Chart: 26.12.3](https://img.shields.io/badge/Chart-26.12.3-blue) ![App: 26.12.3](https://img.shields.io/badge/App-26.12.3-yellow)

Deploy zymtrace's self-hosted backend services - a complete observability platform for CPU and GPU profiling.

**Homepage:** <https://docs.zymtrace.com>

## Source Code

* <https://github.com/zystem-io/zymtrace-charts/tree/main/charts>

## Documentation

For detailed configuration and usage instructions, see:
* [Getting Started](https://docs.zymtrace.com/getting-started)
* [Install Backend](https://docs.zymtrace.com/install/backend)
* [Architecture](https://docs.zymtrace.com/architecture)
* [Authentication](https://docs.zymtrace.com/authentication)
* [Database Configuration](https://docs.zymtrace.com/databases)

## Prerequisites

- Kubernetes 1.19+
- Helm 3.2.0+
- A metrics server installed in your cluster for HPA support
- PV provisioner support in the underlying infrastructure (for persistent storage)
- For Google Cloud SQL with IAM: GKE cluster with Workload Identity configured
- For NetworkPolicies: A CNI that supports NetworkPolicy enforcement (Calico, Cilium, Weave Net, etc.)
#### ⚠️ WARNING: Avoid Data Loss on Upgrades

> **When upgrading image tags, changing license keys, or any partial `helm upgrade` (without `-f`), you MUST include `--reset-then-reuse-values` (or `--reuse-values`) to preserve existing chart values.**
>
> Omitting these flags will reset all values to chart defaults, which can result in **data loss or misconfigured deployments**.
>
> - Use `--reset-then-reuse-values` when upgrading with `--set` (e.g. image tags, license keys)
> - Use `-f <values-file>` when doing a full deployment — no reuse flag needed in that case

## Installation

Add the zymtrace Helm repository:

```bash
helm repo add zymtrace https://helm.zystem.io
helm repo update
```

To search for available versions:

```bash
helm search repo zymtrace --versions
```

### Install with a values file

```bash
helm install backend zymtrace/backend \
  --namespace zymtrace \
  --create-namespace \
  -f backend-values.yaml
```

### Install without a values file (basic)

```bash
helm install backend zymtrace/backend \
  --namespace zymtrace \
  --create-namespace \
  --set global.licenseKey="your-license-key"
```

### Install with external databases

```bash
helm install backend zymtrace/backend \
  --namespace zymtrace \
  --create-namespace \
  --set clickhouse.mode="use_existing" \
  --set clickhouse.use_existing.host="https://clickhouse.example.com:8443" \
  --set clickhouse.use_existing.user="your-user" \
  --set clickhouse.use_existing.password="your-password" \
  --set postgres.mode="use_existing" \
  --set postgres.use_existing.host="postgres.example.com:5432" \
  --set postgres.use_existing.user="your-user" \
  --set postgres.use_existing.password="your-password"
```

## Upgrading

### Upgrade image tag only

```bash
helm upgrade backend zymtrace/backend \
  --namespace zymtrace \
  --reset-then-reuse-values \
  --set services.common.imageTag="NEW_VERSION" \
  --debug
```

### Upgrade license key only

```bash
helm upgrade backend zymtrace/backend \
  --namespace zymtrace \
  --reset-then-reuse-values \
  --set global.licenseKey="NEW_LICENSE_KEY" \
  --debug
```

### Upgrade with a values file (full config)

```bash
helm upgrade --install backend zymtrace/backend \
  --namespace zymtrace \
  --create-namespace \
  -f backend-values.yaml \
  --debug
```

## Key Features

- **Comprehensive Node Placement Control**: Configure nodeSelector, tolerations, and affinity for individual services and databases
- **Advanced Scheduling**: Pod affinity/anti-affinity, node affinity, HPA integration
- **Enhanced Security**: NetworkPolicies for fine-grained database access control
- **Multiple Database Modes**: Create in-cluster or connect to existing ClickHouse, PostgreSQL, and object storage
- **Authentication Options**:  OIDC (Google, Okta, Auth0, Azure AD), or local auth

## Configuration Examples (values file)

See the [Values](#values) section for all available options.

### Basic with Ingress

```yaml
global:
  licenseKey: "your-license-key"

ingress:
  enabled: true
  className: "nginx"
  hosts:
    gateway:
      enabled: true
      host: "zymtrace.company.com"
  tls:
    - secretName: zymtrace-tls
      hosts:
        - zymtrace.company.com
```

### With External Databases

```yaml
clickhouse:
  mode: "use_existing"
  use_existing:
    host: "https://clickhouse.example.com:8443"
    user: "your-username"
    password: "your-password"

postgres:
  mode: "use_existing"
  use_existing:
    host: "postgres.example.com:5432"
    user: "your-username"
    password: "your-password"
    secure: true
```

### With Google Cloud SQL

```yaml
postgres:
  mode: "gcp_cloudsql"
  gcp_cloudsql:
    instance: "my-project:us-central1:zymtrace-pg"
    user: "zt-db@my-project.iam"
    workloadIdentity:
      enabled: true
    serviceAccount: "zymtrace-cloudsql-sa"
```

### With External Object Storage

```yaml
# AWS S3
storage:
  mode: "use_existing"
  use_existing:
    type: "s3"
    s3:
      region: "us-west-2"
      accessKey: "your-access-key"
      secretKey: "your-secret-key"

# Or Google Cloud Storage
storage:
  mode: "use_existing"
  use_existing:
    type: "gcs"
    gcs:
      accessKey: "your-hmac-access-key"
      secretKey: "your-hmac-secret-key"
```

### With External NATS

```yaml
nats:
  mode: "use_existing"
  use_existing:
    addr: "nats://nats.example.com:4222"
    user: "zymtrace"
    passwordSecretName: "zymtrace-nats"  # key: password
```

### With AI Assistant

```yaml
aiAssistant:
  enabled: true

  # Configure one or more AI providers
  anthropic:
    apiKey: "sk-ant-api03-..."

  gemini:
    apiKey: "AIzaSy..."

  openai:
    apiKey: "sk-proj-..."

  # Optional: Custom LLM endpoint (e.g., Groq, Together AI, self-hosted)
  customLLM:
    url: "https://your-llm-endpoint.com/v1/chat/completions"
    apiKey: "your-custom-api-key"
    models: "model-1,model-2"

  # Optional: Advanced configuration
  requestSizeLimit: 20971520  # 20 MiB
  sessionClearFreq: 3600  # 1 hour
```

## Network Security with NetworkPolicies

NetworkPolicies are **enabled by default** and restrict database access:

- **PostgreSQL**: Only accessible from `migrate`, `identity`, `symdb`, `web` and `worker` services
- **ClickHouse**: Only accessible from `ingest`, `web`, `worker` and `migrate` services
- **NATS**: Only accessible from `ingest`, `worker` and `migrate` services, plus the other NATS servers on the cluster port

To disable (e.g., for Flannel clusters):

```yaml
services:
  activateNetworkPolicies: false
```

## Horizontal Pod Autoscaling (HPA)

Enable HPA for automatic scaling based on CPU/memory utilization:

```yaml
services:
  common:
    hpa:
      enabled: true
      minReplicas: 1
      maxReplicas: 10
      targetCPUUtilizationPercentage: 60
      targetMemoryUtilizationPercentage: 70
```

Settings under `services.<service>.hpa` override `services.common.hpa` for that service.
`targetMemoryUtilizationPercentage: 0` disables scaling on memory; `ingest`, `symdb` and `worker` use it by default.

## Values

### Global Configuration

| Key | Type | Description |
|-----|------|-------------|
| global.licenseKey | string | Your zymtrace license key |
| global.namePrefix | string | Prefix for all resource names |
| global.imageRegistry | string | Default registry for all images |
| global.appImageRegistry | string | Specific registry for zymtrace backend services |
| global.registry.requirePullSecret | bool | Whether to use image pull secrets |
| global.registry.username | string | Registry username |
| global.registry.password | string | Registry password |
| global.imagePullPolicy | string | Image pull policy |
| global.migrateServicesToHeadless | bool | Use pre-upgrade hooks for service migration |
| global.skipCapabilityCheck | bool | Skip API capability checks |
| global.skipDBMigrations | bool | Skip running database migrations |
| global.skipPostgresMigration | bool | Skip PostgreSQL migrations specifically |
| global.skipClickHouseMigration | bool | Skip ClickHouse migrations specifically |
| global.skipClickHouseRetention | bool | Leave ClickHouse table TTLs and retention settings untouched during migrations; `clickhouse.retention` is ignored. Needs zymtrace 26.10.1 or later; older images fail the migrate job |

### Authentication

| Key | Type | Description |
|-----|------|-------------|
| auth.type | string | Authentication type: "basic", "oidc", "local", or "none" |
| auth.info.displayName | string | Branding display name for login page |
| auth.info.pictureUri | string | Custom logo URI for login page |
| auth.serviceToken.enabled | bool | Enable service token authentication |
| auth.basic.username | string | Basic auth username |
| auth.basic.password | string | Basic auth password |
| auth.admin.email | string | Admin user email |
| auth.admin.password | string | Admin user password |
| auth.admin.roles | list | Admin user roles |
| auth.cookie.refreshMaxAgeSec | int | Cookie refresh max age in seconds |
| auth.cookie.secure | bool | Use secure cookies |
| auth.cookie.httpOnly | bool | Use HTTP-only cookies |
| auth.validation.issuers | list | List of possible token issuers |
| auth.validation.audiences | list | List of possible token audiences |
| auth.validation.keys.privateKey | string | Private key for token signing (PEM format) |
| auth.validation.keys.publicKey | string | Public key for token validation (PEM format) |
| auth.oidc.provider.clientId | string | OIDC client ID |
| auth.oidc.provider.clientSecret | string | OIDC client secret |
| auth.oidc.provider.issuerUri | string | OIDC issuer URL |
| auth.oidc.provider.redirectUri | string | OIDC redirect URI |
| auth.oidc.provider.scopes | list | OIDC scopes |

### AI Assistant Configuration

| Key | Type | Description | Default |
|-----|------|-------------|---------|
| aiAssistant.enabled | bool | Enable AI Assistant features | `false` |
| aiAssistant.anthropic.apiKey | string | Anthropic Claude API key | - |
| aiAssistant.gemini.apiKey | string | Google Gemini API key | - |
| aiAssistant.openai.apiKey | string | OpenAI API key | - |
| aiAssistant.customLLM.url | string | Custom LLM endpoint URL (OpenAI-compatible) | - |
| aiAssistant.customLLM.apiKey | string | Custom LLM API key | - |
| aiAssistant.customLLM.models | string | Comma-separated list of available custom models | - |
| aiAssistant.requestSizeLimit | int | Maximum request size for AI queries (bytes) | `20971520` (20 MiB) |
| aiAssistant.sessionClearFreq | int | Session cleanup frequency (seconds) | `3600` (1 hour) |
| aiAssistant.mcpServers | list | MCP server configurations | See values.yaml |

For detailed AI Assistant configuration, see the [AI Assistant documentation](https://docs.zymtrace.com/ai-assistant/configure-ai-assistant).

### Global Symbolization

| Key | Type | Description |
|-----|------|-------------|
| globalSymbolization.enabled | bool | Enable global symbolization service |
| globalSymbolization.config.bucketName | string | Global symbolization bucket name |
| globalSymbolization.config.accessKey | string | Global symbolization access key |
| globalSymbolization.config.secretKey | string | Global symbolization secret key |
| globalSymbolization.config.region | string | Global symbolization region |
| globalSymbolization.config.endpoint | string | Global symbolization endpoint |

### ClickHouse Configuration

| Key | Type | Description |
|-----|------|-------------|
| clickhouse.mode | string | Mode: "create" or "use_existing" |
| clickhouse.nodeSelector | object | Node selector for ClickHouse |
| clickhouse.tolerations | list | Tolerations for ClickHouse |
| clickhouse.affinity | object | Affinity rules for ClickHouse |
| clickhouse.retention | object | ClickHouse data retention applied by the migration job; see values.yaml for the schema |
| clickhouse.retention.apply | string | How retention `ALTER`s run: `sync` (default) waits and fails past `distributed_ddl_task_timeout`; `async` submits without waiting |
| clickhouse.retention.common.delete | object | Deletion rule for profiling data: `{ after-hours: N }` or `disabled` |
| clickhouse.retention.recommendations.delete | object | Deletion rule for recommendations: `{ after-hours: N }` or `disabled` |
| clickhouse.create.image.repository | string | ClickHouse image repository |
| clickhouse.create.image.tag | string | ClickHouse image tag |
| clickhouse.create.config.user | string | ClickHouse username |
| clickhouse.create.config.password | string | ClickHouse password |
| clickhouse.create.config.database | string | ClickHouse database prefix |
| clickhouse.create.service.http.port | int | ClickHouse HTTP port |
| clickhouse.create.service.native.port | int | ClickHouse native port |
| clickhouse.create.replicas | int | Number of ClickHouse replicas |
| clickhouse.create.resources | object | ClickHouse resource requests/limits |
| clickhouse.create.storage.type | string | Storage type: "persistent" or "empty_dir" |
| clickhouse.create.storage.size | string | Storage size |
| clickhouse.create.storage.className | string | Storage class name |
| clickhouse.create.storage.existing_pvc.pvcName | string | Name of existing PVC to use |
| clickhouse.create.storage.existing_pvc.subPath | string | Optional: subdirectory within PVC (useful for shared storage) |
| clickhouse.create.extraConfig | string | Extra ClickHouse server config XML, mounted as `config.d/extra-config.xml`; changing it restarts the pod. See values.yaml for a merge-pool example and its constraints |
| clickhouse.use_existing.host | string | External ClickHouse URL (http://host:8123) |
| clickhouse.use_existing.user | string | External ClickHouse username |
| clickhouse.use_existing.password | string | External ClickHouse password |
| clickhouse.use_existing.database | string | External ClickHouse database prefix |
| clickhouse.use_existing.clusterName | string | ClickHouse cluster name for distributed setups |
| clickhouse.use_existing.autoCreateDBs | bool | Auto-create databases |

### PostgreSQL Configuration

| Key | Type | Description |
|-----|------|-------------|
| postgres.mode | string | Mode: "create", "use_existing", "aws_aurora", or "gcp_cloudsql" |
| postgres.nodeSelector | object | Node selector for PostgreSQL |
| postgres.tolerations | list | Tolerations for PostgreSQL |
| postgres.affinity | object | Affinity rules for PostgreSQL |
| postgres.create.image.repository | string | PostgreSQL image repository |
| postgres.create.image.tag | string | PostgreSQL image tag |
| postgres.create.config.user | string | PostgreSQL username |
| postgres.create.config.password | string | PostgreSQL password |
| postgres.create.config.maxConnections | int | PostgreSQL `max_connections`; must cover replicas × `postgresPoolSize` of identity, symdb, web and worker. Raise `postgres.create.resources` memory with it (~2Mi per connection) |
| postgres.create.service.port | int | PostgreSQL port |
| postgres.create.replicas | int | Number of PostgreSQL replicas |
| postgres.create.resources | object | PostgreSQL resource requests/limits |
| postgres.create.storage.type | string | Storage type: "persistent" |
| postgres.create.storage.size | string | Storage size |
| postgres.create.storage.className | string | Storage class name |
| postgres.create.storage.existing_pvc.pvcName | string | Name of existing PVC to use |
| postgres.create.storage.existing_pvc.subPath | string | Optional: subdirectory within PVC (useful for shared storage) |
| postgres.use_existing.host | string | External PostgreSQL host:port |
| postgres.use_existing.user | string | External PostgreSQL username |
| postgres.use_existing.password | string | External PostgreSQL password |
| postgres.use_existing.useIAM | string | Use IAM authentication (null or "aws") |
| postgres.use_existing.awsRegion | string | AWS region for IAM auth |
| postgres.use_existing.database | string | External PostgreSQL database prefix |
| postgres.use_existing.secure | bool | Enable TLS/secure connection |
| postgres.use_existing.autoCreateDBs | bool | Auto-create databases |
| postgres.gcp_cloudsql.instance | string | Cloud SQL instance (PROJECT:REGION:INSTANCE) |
| postgres.gcp_cloudsql.user | string | Cloud SQL IAM user |
| postgres.gcp_cloudsql.database | string | Cloud SQL database prefix |
| postgres.gcp_cloudsql.autoCreateDBs | bool | Auto-create databases |
| postgres.gcp_cloudsql.privateIP | bool | Use private IP connectivity |
| postgres.gcp_cloudsql.workloadIdentity.enabled | bool | Enable Workload Identity |
| postgres.gcp_cloudsql.proxy.image.repository | string | Cloud SQL Proxy image repository |
| postgres.gcp_cloudsql.proxy.image.tag | string | Cloud SQL Proxy image tag |
| postgres.gcp_cloudsql.proxy.resources | object | Proxy resource requests/limits |
| postgres.gcp_cloudsql.proxy.port | int | Proxy port |
| postgres.gcp_cloudsql.serviceAccount | string | Kubernetes service account for Workload Identity |
| postgres.gcp_cloudsql.replicas | int | Number of proxy replicas |
| postgres.gcp_cloudsql.hpa.enabled | bool | Enable HPA for proxy |
| postgres.gcp_cloudsql.hpa.minReplicas | int | Minimum proxy replicas |
| postgres.gcp_cloudsql.hpa.maxReplicas | int | Maximum proxy replicas |

### Object Storage Configuration

| Key | Type | Description |
|-----|------|-------------|
| storage.mode | string | Mode: "create" or "use_existing" |
| storage.nodeSelector | object | Node selector for MinIO |
| storage.tolerations | list | Tolerations for MinIO |
| storage.affinity | object | Affinity rules for MinIO |
| storage.create.image.repository | string | MinIO image repository |
| storage.create.image.tag | string | MinIO image tag |
| storage.create.config.user | string | MinIO access key |
| storage.create.config.password | string | MinIO secret key |
| storage.create.service.api.port | int | MinIO API port |
| storage.create.service.console.port | int | MinIO console port |
| storage.create.replicas | int | Number of MinIO replicas |
| storage.create.resources | object | MinIO resource requests/limits |
| storage.create.storage.type | string | Storage type: "persistent" |
| storage.create.storage.size | string | Storage size |
| storage.create.storage.className | string | Storage class name |
| storage.create.storage.existing_pvc.pvcName | string | Name of existing PVC to use |
| storage.create.storage.existing_pvc.subPath | string | Optional: subdirectory within PVC (useful for shared storage) |
| storage.use_existing.type | string | External storage type: "minio", "s3", or "gcs" |
| storage.use_existing.minio.endpoint | string | MinIO endpoint URL |
| storage.use_existing.minio.user | string | MinIO access key |
| storage.use_existing.minio.password | string | MinIO secret key |
| storage.use_existing.s3.region | string | AWS S3 region |
| storage.use_existing.s3.accessKey | string | AWS S3 access key |
| storage.use_existing.s3.secretKey | string | AWS S3 secret key |
| storage.use_existing.s3.useIAM | string | Use IAM authentication (null or "aws") |
| storage.use_existing.gcs.endpoint | string | GCS S3-compatible endpoint |
| storage.use_existing.gcs.accessKey | string | GCS HMAC access key |
| storage.use_existing.gcs.secretKey | string | GCS HMAC secret key |
| storage.buckets.symbols | string | Symbol storage bucket name |

### NATS Configuration

NATS JetStream queues profiling events between `ingest` and `worker`. The default is a single
server with one persistent volume. 

`nats.create.replicas: 3` runs a cluster that spreads the streams over three servers.

Streams are not replicated by default. If you need HA, set `nats.streams.replicas: 3`. The KV
buckets through which the `worker` replicas coordinate get a copy on every NATS server (at most 5)
in `create` mode, and `nats.streams.replicas` copies in `use_existing` mode.

In `create` mode, set the NATS replica storage size (`nats.create.storage.size`, at least `4Gi`).
The chart automatically sets JetStream's `max_file_store` to 90% of that size and caps each of the
112 streams (96 event + 16 symbol) at `floor(max_file_store / 112)`.

In `use_existing` mode, set `nats.use_existing.streamMaxBytes` (at least `32Mi`)
and configure each external NATS server with JetStream enabled, `max_payload` of exactly `32MB`,
`max_pending >= 4GB` (with a memory limit at least `4Gi` higher), `max_file_store >= 112 × streamMaxBytes`, 
and disk at least `max_file_store / 0.9`.

Stream compression (`nats.streams.compression`) is disabled by default. Setting it to `true`
enables S2 compression on disk. Stream limits count uncompressed bytes, so compression saves disk
space and disk writes without increasing how many messages a stream holds. A NATS server applies
a changed setting to existing streams only after it restarts
(`kubectl rollout restart statefulset -l app=<namePrefix>-nats`, where `<namePrefix>` is
`global.namePrefix`, default `zymtrace`), and only to newly written data.

| Key | Type | Description |
|-----|------|-------------|
| nats.mode | string | Mode: "create" or "use_existing" |
| nats.nodeSelector | object | Node selector for NATS |
| nats.tolerations | list | Tolerations for NATS |
| nats.affinity | object | Affinity rules for NATS; with `replicas > 1` defaults to preferred anti-affinity across nodes |
| nats.streams.maxAgeSec | int | Seconds a message stays in a stream before the oldest are discarded |
| nats.streams.replicas | int | Copies of every message across NATS servers (1–5, default 1); must not exceed `nats.create.replicas`. In `use_existing` mode, also the copies of the worker KV buckets |
| nats.streams.compression | bool | S2-compress the stream files on disk (default `false`) |
| nats.create.image.repository | string | NATS image repository |
| nats.create.image.tag | string | NATS image tag |
| nats.create.config.user | string | NATS username |
| nats.create.config.password | string | NATS password |
| nats.create.config.maxPending | string | Per-client server buffer before the client is dropped as a slow consumer |
| nats.create.config.jetstream.maxMemoryStore | string | JetStream memory store limit |
| nats.create.config.clusterName | string | NATS cluster name (replicas > 1) |
| nats.create.service.client.port | int | Client port |
| nats.create.service.cluster.port | int | Cluster route port (replicas > 1) |
| nats.create.service.monitor.port | int | Monitoring port (`/healthz`, `/varz`) |
| nats.create.replicas | int | Number of NATS servers: 1, or an odd number (3, 5) for a JetStream cluster |
| nats.create.podDisruptionBudget.enabled | bool | Create a PodDisruptionBudget with `maxUnavailable: 1` (replicas > 1) |
| nats.create.resources | object | NATS resource requests/limits; memory limit must be at least `4Gi` above `maxPending` (`GOMEMLIMIT` is set to 80% of it) |
| nats.create.storage.type | string | Storage type: "persistent" (one PVC per server) or "empty_dir" |
| nats.create.storage.size | string | NATS replica storage size (per-replica PVC size, minimum `4Gi`); JetStream `max_file_store` (90%) and per-stream `max_bytes` (`floor(max_file_store / 112)`) derive from this |
| nats.create.storage.className | string | Storage class name |
| nats.create.healthProbes | object | Startup, liveness and readiness probe timings |
| nats.use_existing.addr | string | External NATS URL (`nats://host:4222`); JetStream must be enabled |
| nats.use_existing.user | string | External NATS username |
| nats.use_existing.password | string | External NATS password |
| nats.use_existing.passwordSecretName | string | Existing Secret holding the password; takes precedence over `password` |
| nats.use_existing.passwordSecretKey | string | Key inside that Secret |
| nats.use_existing.streamMaxBytes | string/int | Per-stream byte cap across all 112 streams (default `"256Mi"`, minimum `32Mi`) |

### Services Configuration

| Key | Type | Description |
|-----|------|-------------|
| services.activateNetworkPolicies | bool | Enable NetworkPolicy creation |
| services.healthProbes.liveness | bool | Enable liveness probes for all services |
| services.healthProbes.readiness | bool | Default readiness setting for services without an override (default `false`) |
| services.ingest.healthProbes.readiness | bool | Enable the ingest readiness probe (default `true`). Set to `false` to disable it even when global readiness is enabled. |
| services.common.imageTag | string | Common image tag for all services |
| services.common.nodeSelector | object | Common node selector for all services |
| services.common.tolerations | list | Common tolerations for all services |
| services.common.affinity | object | Common affinity rules for all services |
| services.common.env | object | Common environment variables for all services |
| services.common.hpa.enabled | bool | Enable HPA for all services |
| services.common.hpa.minReplicas | int | Default minimum replicas for HPA |
| services.common.hpa.maxReplicas | int | Default maximum replicas for HPA |
| services.common.hpa.targetCPUUtilizationPercentage | int | Default CPU target for HPA |
| services.common.hpa.targetMemoryUtilizationPercentage | int | Default memory target for HPA; `0` disables scaling on memory |
| services.common.hpa.behavior | object | Scale-up and scale-down rules for HPA |

### Individual Service Configuration

Each service (`ingest`, `web`, `symdb`, `ui`, `identity`, `migrate`, `gateway`) supports:

| Key | Type | Description |
|-----|------|-------------|
| services.&lt;service&gt;.image.repository | string | Service image repository |
| services.&lt;service&gt;.image.tag | string | Service image tag |
| services.&lt;service&gt;.port | int | Service port |
| services.&lt;service&gt;.replicas | int | Number of replicas |
| services.&lt;service&gt;.resources | object | Resource requests/limits |
| services.&lt;service&gt;.nodeSelector | object | Node selector (overrides common) |
| services.&lt;service&gt;.tolerations | list | Tolerations (overrides common) |
| services.&lt;service&gt;.affinity | object | Affinity rules (overrides common) |
| services.&lt;service&gt;.env | object | Environment variables (service-specific) |
| services.&lt;service&gt;.hpa.enabled | bool | Enable HPA for this service |
| services.&lt;service&gt;.hpa.minReplicas | int | Minimum replicas for HPA |
| services.&lt;service&gt;.hpa.maxReplicas | int | Maximum replicas for HPA |
| services.&lt;service&gt;.hpa.targetMemoryUtilizationPercentage | int | Memory target for HPA (`ingest`, `symdb` and `worker` default to `0`) |
| services.&lt;service&gt;.postgresPoolSize | int | Max PostgreSQL connections per pod (`identity`: 16, `symdb`: 8, `web`: 4, `worker`: 1) |

### Gateway Service

| Key | Type | Description |
|-----|------|-------------|
| services.gateway.service.type | string | Service type: ClusterIP, NodePort, or LoadBalancer |
| services.gateway.service.nodePort | string | Node port when service type is NodePort |
| services.gateway.port | int | Gateway HTTP port |
| services.gateway.portTrusted | int | Gateway trusted port |
| services.gateway.adminPort | int | Gateway admin port |
| services.gateway.xff_append | bool | Append X-Forwarded-For header |
| services.gateway.xff_num_trusted_hops | int | Number of trusted hops for XFF |
| services.gateway.mtls.enabled | bool | Enable mTLS for Gateway |
| services.gateway.mtls.cert | string | Server certificate (PEM format) |
| services.gateway.mtls.key | string | Server private key (PEM format) |
| services.gateway.mtls.ca | string | CA certificate for client validation (PEM format) |
| services.gateway.mtls.port | int | mTLS port |

### Ingress Configuration

| Key | Type | Description |
|-----|------|-------------|
| ingress.enabled | bool | Enable ingress creation |
| ingress.className | string | Ingress class name (nginx, traefik, alb) |
| ingress.annotations | object | Common ingress annotations |
| ingress.hosts.gateway.enabled | bool | Enable gateway ingress |
| ingress.hosts.gateway.host | string | Gateway hostname |
| ingress.hosts.gateway.paths | list | Gateway paths |
| ingress.hosts.gateway.annotations | object | Gateway-specific annotations |
| ingress.hosts.gateway.mtls.enabled | bool | Enable mTLS ingress |
| ingress.hosts.gateway.mtls.host | string | mTLS hostname |
| ingress.hosts.gateway.mtls.paths | list | mTLS paths |
| ingress.hosts.gateway.mtls.annotations | object | mTLS-specific annotations |
| ingress.tls | list | TLS configuration |

### RBAC Configuration

| Key | Type | Description |
|-----|------|-------------|
| rbac.create | bool | Create RBAC resources |
| rbac.rules | list | RBAC rules |
| serviceAccount.annotations | object | Service account annotations |


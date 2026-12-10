# Zymtrace Profiler Chart

![Chart: 26.12.1](https://img.shields.io/badge/Chart-26.12.1-blue) ![App: 26.12.1](https://img.shields.io/badge/App-26.12.1-yellow)

Deploy zymtrace's profiler agent - a lightweight, low-overhead continuous profiler for CPU and GPU workloads.

**Homepage:** <https://docs.zymtrace.com>

## Source Code

* <https://github.com/zystem-io/zymtrace-charts/tree/main/charts>

## Documentation

For detailed configuration and usage instructions, see:
* [Profiler Configuration](https://docs.zymtrace.com/profiler-configuration)
* [Install Profiler](https://docs.zymtrace.com/install/profiler/install-profiler)
* [Environment Variables and CLI Arguments Reference](https://docs.zymtrace.com/profiler-configuration)
* [GPU Metrics](https://docs.zymtrace.com/gpu-metrics)

## Prerequisites

- Kubernetes 1.19+
- Helm 3.0+

#### ⚠️ WARNING: Avoid Data Loss on Upgrades

> **When upgrading image tags or any partial `helm upgrade` (without `-f`), you MUST include `--reset-then-reuse-values` (or `--reuse-values`) to preserve existing chart values.**
>
> Omitting these flags will reset all values to chart defaults, which can result in **misconfigured deployments**.
>
> - Use `--reset-then-reuse-values` when upgrading with `--set` (e.g. image tags)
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
helm install profiler zymtrace/profiler \
  --namespace zymtrace \
  --create-namespace \
  -f profiler-values.yaml
```

### Install without a values file (GPU profiling with metrics)

```bash
helm install profiler zymtrace/profiler \
  --namespace zymtrace \
  --create-namespace \
  --set profiler.gpuProfiler.enabled=true \
  --set profiler.args[0]="--collection-agent=zymtrace-gateway.zymtrace.svc.cluster.local:80" \
  --set profiler.args[1]="--disable-tls" \
  --set profiler.args[2]="--enable-gpu-metrics" \
  --set profiler.args[3]="--nvml-auto-scan"
```

> **Note:** Use `--nvml-path=/path/to/libnvidia-ml.so` instead of `--nvml-auto-scan` if you know the exact NVML library path.

### Install without a values file (CPU profiling only)

```bash
helm install profiler zymtrace/profiler \
  --namespace zymtrace \
  --create-namespace \
  --set profiler.args[0]="--collection-agent=zymtrace-gateway.zymtrace.svc.cluster.local:80" \
  --set profiler.args[1]="--disable-tls"
```

> **Note:** For CPU-only profiling, simply omit `profiler.gpuProfiler.enabled`, `--enable-gpu-metrics`, and `--nvml-auto-scan` options.

## Upgrading

### Upgrade image tag only

```bash
helm upgrade profiler zymtrace/profiler \
  --namespace zymtrace \
  --reset-then-reuse-values \
  --set profiler.image.tag="NEW_VERSION" \
  --debug
```

### Upgrade with a values file (full config)

```bash
helm upgrade --install profiler zymtrace/profiler \
  --namespace zymtrace \
  --create-namespace \
  -f profiler-values.yaml \
  --debug
```

## Configuration Examples (values file)

### CPU Profiling Only

```yaml
profiler:
  args:
    - "--collection-agent=zymtrace-gateway.zymtrace.svc.cluster.local:80"
    - "--disable-tls"
```

### CUDA (NVIDIA) Profiling with GPU Metrics

```yaml
profiler:
  gpuProfiler:
    enabled: true  # Enables GPU kernel profiling
  args:
    - "--collection-agent=zymtrace-gateway.zymtrace.svc.cluster.local:80"
    - "--disable-tls"
    - "--enable-gpu-metrics"  # Enables GPU metrics collection
    - "--nvml-auto-scan"
```

### CUDA Profiling with GPU Metrics (explicit NVML path)

```yaml
profiler:
  gpuProfiler:
    enabled: true  # Enables GPU kernel profiling
  args:
    - "--collection-agent=zymtrace-gateway.zymtrace.svc.cluster.local:80"
    - "--disable-tls"
    - "--enable-gpu-metrics"  # Enables GPU metrics collection
    - "--nvml-path=/usr/lib/x86_64-linux-gnu/libnvidia-ml.so.1"
```

### CUDA Profiling Only (without GPU metrics)

```yaml
profiler:
  gpuProfiler:
    enabled: true
  args:
    - "--collection-agent=zymtrace-gateway.zymtrace.svc.cluster.local:80"
    - "--disable-tls"
```

### ROCm (AMD) Profiling with GPU Metrics

```yaml
profiler:
  gpuProfiler:
    enabled: true  # Enables GPU kernel profiling
  args:
    - "--collection-agent=zymtrace-gateway.zymtrace.svc.cluster.local:80"
    - "--disable-tls"
    - "--enable-gpu-metrics"  # Enables GPU metrics collection
```

> **Note:** `profiler.gpuProfiler.enabled` covers both NVIDIA and AMD GPUs, so clusters with both need no extra settings.

### Target GPU Nodes Only

```yaml
profiler:
  gpuProfiler:
    enabled: true
  nodeSelector:
    nvidia.com/gpu: "true"
  args:
    - "--collection-agent=zymtrace-gateway.zymtrace.svc.cluster.local:80"
    - "--disable-tls"
    - "--enable-gpu-metrics"
    - "--nvml-auto-scan"
```

### GPU Profiling with Custom Tags

```yaml
profiler:
  gpuProfiler:
    enabled: true
  args:
    - "--collection-agent=zymtrace-gateway.zymtrace.svc.cluster.local:80"
    - "--disable-tls"
    - "--enable-gpu-metrics"
    - "--nvml-auto-scan"
    - "--tags=cloud_region:us-central1;env:staging"
```

### Full GPU Configuration Example

```yaml
profiler:
  gpuProfiler:
    enabled: true
    hostMountPath: "/var/lib/zymtrace/profiler"
  args:
    - "--collection-agent=zymtrace-gateway.zymtrace.svc.cluster.local:80"
    - "--disable-tls"
    - "--enable-gpu-metrics"
    - "--nvml-auto-scan"
    - "--tags=cloud_region:us-central1;env:production"
  nodeSelector:
    nvidia.com/gpu: "true"
  resources:
    requests:
      cpu: "200m"
      memory: "256Mi"
    limits:
      cpu: "1000m"
      memory: "1Gi"
```

## Values

| Key | Type | Description |
|-----|------|-------------|
| global.namePrefix | string | Prefix for resource names |
| global.imageRegistry | string | Container image registry |
| global.registry.requirePullSecret | bool | Whether to require image pull secret |
| global.imagePullPolicy | string | Image pull policy |
| global.ClusterMetadata.cluster_id | string | Cluster ID to add as a tag to the profiler agent |
| rbac.create | bool | Create RBAC resources |
| rbac.rules | list | RBAC rules for the profiler |
| serviceAccount.annotations | object | Annotations for the service account (e.g., for IAM roles) |
| profiler.image.repository | string | Profiler image repository |
| profiler.image.tag | string | Profiler image tag (override with `--set profiler.image.tag=<version>`) |
| profiler.updateStrategy.maxUnavailable | int or string | Max pods (or percentage, e.g. `25%`) replaced at once during a DaemonSet rollout (default `1`) |
| profiler.securityContext.capabilities.add | list | Required SYS permissions |
| profiler.gpuProfiler.enabled | bool | Enable GPU profiling for NVIDIA (CUDA) and AMD (ROCm) GPUs (default `false`) |
| profiler.gpuProfiler.hostMountPath | string | Host path for the GPU profiler libraries (default `/var/lib/zymtrace/profiler`) |
| profiler.cudaProfiler.enabled | bool | **Deprecated**, use `profiler.gpuProfiler.enabled`. Only read when `profiler.gpuProfiler.enabled` is unset |
| profiler.cudaProfiler.hostMountPath | string | **Deprecated**, use `profiler.gpuProfiler.hostMountPath`. Only read when `profiler.gpuProfiler.hostMountPath` is unset |
| profiler.args | list | Arguments passed to the profiler. See [CLI Args](https://docs.zymtrace.com/profiler-configuration) |
| profiler.env | object | Environment variables. See [Env Variables](https://docs.zymtrace.com/profiler-configuration) |
| profiler.env.fieldRefs.NODE_NAME | bool | Enable NODE_NAME from Kubernetes downward API (maps to spec.nodeName) |
| profiler.env.fieldRefs.KUBERNETES_NODE_NAME | bool | Enable KUBERNETES_NODE_NAME from Kubernetes downward API (maps to spec.nodeName) |
| profiler.resources.requests.cpu | string | CPU request |
| profiler.resources.requests.memory | string | Memory request |
| profiler.resources.limits.cpu | string | CPU limit |
| profiler.resources.limits.memory | string | Memory limit |
| profiler.nodeSelector | object | Node selector for pod assignment |
| profiler.tolerations | list | Tolerations for pod assignment (includes NVIDIA and AMD GPU node tolerations by default) |
| profiler.affinity | object | Affinity rules for pod assignment |


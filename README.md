# Kubernetes Labs

Hands-on labs from the **Kubernetes Arabic Course** (30 videos), practiced on a local **kind** cluster on macOS. There is one lab per course topic, in playlist order, plus a final project that puts everything together.

> These are personal practice exercises, not an official curriculum. All work was done on a local kind cluster, never on a work or production cluster.

## Environment

| Item | Value |
|------|-------|
| OS | macOS |
| Cluster | kind (local, runs inside Docker) |
| Tools | Docker, kind, kubectl |
| Ingress controller | <fill in: e.g. NGINX Inc. (`nginx.org/ingress-controller`) or Cloud Provider KIND> |

## Repository structure

```
k8s-labs/
├── hello/      # Dockerfile for the custom image used in Lab 1
├── lab1/       # Cluster, architecture and local images
├── lab2/       # Namespaces, quotas and limits
├── lab3/       # Labels, selectors and nodes
├── lab4/       # Pods and multi-container pods
├── lab5/       # Deployments and rollout strategies
├── lab6/       # Services and service types
├── lab7/       # Ingress
└── project/    # Final project: company app (00 to 06 YAML files)
```

## Labs

| Lab | Course videos | Topic | What I practiced |
|-----|---------------|-------|------------------|
| 1 | 1-11 | Cluster, architecture and local images | Control plane and worker components, kind clusters and contexts, building a versioned image, loading it into kind, running it as a pod, optional local registry |
| 2 | 12-14 | Namespaces, quotas and limits | Namespaces, `LimitRange` defaults, `ResourceQuota`, reading quota rejection errors |
| 3 | 15-16 | Labels, selectors and nodes | Equality and set-based selectors, relabeling live pods, node labels, `nodeSelector`, why a pod stays `Pending` |
| 4 | 17-19 | Pods and multi-container pods | Pod manifests, `exec` and `logs`, `restartPolicy`, sidecar sharing an `emptyDir` volume |
| 5 | 20-22 | Deployments and rollout strategies | Replicas and self-healing, rolling updates, rollout history, rollback, `maxSurge` / `maxUnavailable`, scaling |
| 6 | 23-26 | Services and service types | ClusterIP, DNS names, selectors and endpoints, NodePort, LoadBalancer (and why it stays `<pending>` on plain kind) |
| 7 | 27-29 | Ingress | Path-based routing to two apps through a single entry point, debugging a 404 |
| Project | 1-30 | Final project: company app | Everything combined, plus ConfigMaps and Secrets |

## Lab summaries

### Lab 1: Cluster, architecture and local images
- Drew the cluster architecture from memory: API server, etcd, scheduler, controller manager, kubelet, kube-proxy, container runtime.
- Created and deleted a second kind cluster and switched between contexts.
- Built `hello-web:v1` (a version tag, never `latest`), loaded it with `kind load docker-image`, and ran it with `imagePullPolicy: IfNotPresent`.
- **Takeaway:** kind cannot see local Docker images until you load them into the cluster.

### Lab 2: Namespaces, quotas and limits
- Created a `practice` namespace and set it as the default context namespace.
- A `LimitRange` gave default requests and limits to pods that set none.
- A `ResourceQuota` (4 pods, 1 CPU, 1Gi memory) rejected pods once the cap was reached.
- **Takeaway:** when a pod is rejected, the error names the object that rejected it.

### Lab 3: Labels, selectors and nodes
- Filtered pods with `-l` using `=`, `!=`, comma (AND), and `in (...)`.
- Changed a label on a running pod and watched selectors pick it up.
- Labeled a node and pinned a pod to it with `nodeSelector`; a wrong value left the pod `Pending`.
- **Takeaway:** labels and selectors are how Kubernetes objects find each other.

### Lab 4: Pods and multi-container pods
- Wrote pod manifests by hand, used `exec` and `logs`, and recreated pods from the same file.
- Killed PID 1 and watched the container restart because `restartPolicy` is `Always`.
- Built a pod with an app container and a sidecar sharing an `emptyDir` volume.
- **Takeaway:** containers that need to share storage or lifecycle belong in one pod; otherwise use separate pods.

### Lab 5: Deployments and rollout strategies
- A Deployment with 3 replicas recreated a deleted pod, unlike a bare pod.
- Performed a rolling update, set a bad image tag (`ImagePullBackOff`), and rolled back with `rollout undo`.
- Tuned `maxSurge` and `maxUnavailable`, and scaled up and down.
- **Takeaway:** a Deployment continuously reconciles desired state with actual state.

### Lab 6: Services and service types
- Exposed a Deployment as a ClusterIP Service and reached it by short DNS name, full DNS name, and ClusterIP.
- Broke the selector on purpose and confirmed the Service had no endpoints.
- Compared ClusterIP, NodePort, and LoadBalancer.
- **Takeaway:** a request flows DNS name → Service → endpoint → pod, tied together by the label selector.

### Lab 7: Ingress
- Routed `/a` to `app-a` and `/b` to `app-b` through one port using path-based rules.
- Reached the cluster through `kubectl port-forward` to the ingress controller service.
- Debugged a `404 Not Found` on both paths.
- **Takeaway:** an Ingress object does nothing without a controller, and controllers differ in behavior. Check which one you have with `kubectl get ingressclass`.

### Lab 7 troubleshooting: 404 Not Found on both paths
- **Symptom:** `curl localhost:8080/a` and `/b` both returned the nginx `404 Not Found` page, even though the Ingress was created and `kubectl get ingress` listed it.
- **Checked:** pods and services in `lab-ingress` were healthy; the port-forward targeted the correct controller service.
- **Cause:** <fill in after confirming with `kubectl describe ingress paths -n lab-ingress`>
- **Fix:** <fill in what you changed>

---

# Final Project: Company App

Deploy a small web app on kind the way it would be done at work, using everything from the labs. The goal is that **anyone (including future me) can rebuild the whole app from this repository alone**.

## Architecture

```
curl -H "Host: web.local"
        │
        ▼
   Ingress (web-ingress)        host web.local, path /
        │
        ▼
   Service (web-svc)            ClusterIP, selector app=web
        │
        ▼
   Deployment (web)             3 replicas, nginx
        │   envFrom
        ▼
   ConfigMap (app-config) + Secret (app-secret)

All objects live in the namespace `company-app`,
capped by a ResourceQuota and a LimitRange.
```

## Objects and what each one does

| File | Object | Purpose |
|------|--------|---------|
| `00-namespace.yaml` | Namespace `company-app` | Isolates everything in the project |
| `01-limits.yaml` | ResourceQuota `app-quota` | Caps the namespace at 6 pods |
| `01-limits.yaml` | LimitRange `app-limits` | Gives containers default requests and limits |
| `02-configmap.yaml` | ConfigMap `app-config` | Non-secret settings: `APP_ENV`, `APP_MESSAGE` |
| `03-secret.yaml` | Secret `app-secret` | Fake practice password `DB_PASSWORD` (never commit a real secret) |
| `04-deployment.yaml` | Deployment `web` | 3 nginx replicas, label `app=web`, config injected with `envFrom` |
| `05-service.yaml` | Service `web-svc` | Stable ClusterIP and DNS name in front of the pods |
| `06-ingress.yaml` | Ingress `web-ingress` | Routes host `web.local` to `web-svc` |

The numbered file names make `kubectl apply -f .` run them in the right order.

## Step 1: Project folder and namespace

```bash
mkdir -p ~/k8s-labs/project && cd ~/k8s-labs/project

cat > 00-namespace.yaml <<'EOF'
apiVersion: v1
kind: Namespace
metadata:
  name: company-app
EOF

kubectl apply -f 00-namespace.yaml
```

**Check:** `kubectl get namespace company-app`

## Step 2: ResourceQuota and LimitRange

At most 6 pods, plus default requests and limits for every container.

```bash
cat > 01-limits.yaml <<'EOF'
apiVersion: v1
kind: ResourceQuota
metadata:
  name: app-quota
  namespace: company-app
spec:
  hard:
    pods: "6"
---
apiVersion: v1
kind: LimitRange
metadata:
  name: app-limits
  namespace: company-app
spec:
  limits:
  - type: Container
    defaultRequest:
      cpu: 50m
      memory: 32Mi
    default:
      cpu: 200m
      memory: 128Mi
EOF

kubectl apply -f 01-limits.yaml
```

**Check:** `kubectl describe quota app-quota -n company-app`

## Step 3: ConfigMap

Not covered in the course videos, so I read the ConfigMaps page in the Kubernetes docs first.

```bash
cat > 02-configmap.yaml <<'EOF'
apiVersion: v1
kind: ConfigMap
metadata:
  name: app-config
  namespace: company-app
data:
  APP_ENV: prod
  APP_MESSAGE: hello
EOF

kubectl apply -f 02-configmap.yaml
```

**Check:** `kubectl get configmap app-config -n company-app -o yaml`

## Step 4: Secret

> The value below is **fake**, so it is safe to keep in the file for this practice. Never put a real password in a file or in Git.

```bash
cat > 03-secret.yaml <<'EOF'
apiVersion: v1
kind: Secret
metadata:
  name: app-secret
  namespace: company-app
type: Opaque
stringData:
  DB_PASSWORD: not-a-real-password
EOF

kubectl apply -f 03-secret.yaml
```

**Check:** `kubectl get secret app-secret -n company-app`

## Step 5: Deployment

3 replicas with the label `app=web`. `envFrom` injects every ConfigMap and Secret value as an environment variable.

```bash
cat > 04-deployment.yaml <<'EOF'
apiVersion: apps/v1
kind: Deployment
metadata:
  name: web
  namespace: company-app
spec:
  replicas: 3
  selector:
    matchLabels:
      app: web
  template:
    metadata:
      labels:
        app: web
    spec:
      containers:
      - name: nginx
        image: nginx:1.26-alpine
        envFrom:
        - configMapRef:
            name: app-config
        - secretRef:
            name: app-secret
EOF

kubectl apply -f 04-deployment.yaml
```

## Step 6: Verify pods and environment variables

```bash
kubectl get pods -n company-app
kubectl exec -n company-app deploy/web -- env | grep -E "APP_|DB_"
```

**Check:** 3 pods are `Running`, and `APP_ENV`, `APP_MESSAGE`, and `DB_PASSWORD` are printed.

## Step 7: Service

ClusterIP Service that selects `app=web`.

```bash
cat > 05-service.yaml <<'EOF'
apiVersion: v1
kind: Service
metadata:
  name: web-svc
  namespace: company-app
spec:
  selector:
    app: web
  ports:
  - port: 80
    targetPort: 80
EOF

kubectl apply -f 05-service.yaml

kubectl run tmp -n company-app --rm -it --image=busybox:1.36 --restart=Never -- wget -qO- web-svc
```

**Check:** the nginx welcome page is returned through the DNS name `web-svc`. Also confirm endpoints exist: `kubectl get endpoints web-svc -n company-app`.

## Step 8: Ingress

Routes the hostname `web.local` to `web-svc`. An Ingress does nothing until a controller serves it, so the controller must be running first (Cloud Provider KIND, or the ingress controller installed on the cluster).

```bash
cat > 06-ingress.yaml <<'EOF'
apiVersion: networking.k8s.io/v1
kind: Ingress
metadata:
  name: web-ingress
  namespace: company-app
spec:
  rules:
  - host: web.local
    http:
      paths:
      - path: /
        pathType: Prefix
        backend:
          service:
            name: web-svc
            port:
              number: 80
EOF

kubectl apply -f 06-ingress.yaml
```

Test by sending the `Host` header, so there is no need to edit `/etc/hosts`:

```bash
# With Cloud Provider KIND (the Ingress gets an IP)
IP=$(kubectl get ingress web-ingress -n company-app -o jsonpath="{.status.loadBalancer.ingress[0].ip}")
curl -H "Host: web.local" http://$IP/

# With a port-forward to the controller instead (adjust namespace and service to your cluster)
kubectl port-forward -n nginx-ingress svc/nginx-ingress 8080:80
curl -H "Host: web.local" http://localhost:8080/
```

**Check:** the nginx welcome page is returned through the Ingress.

> Note: Ingress NGINX was retired by Kubernetes in March 2026 and gets no more fixes, so it is not recommended for new setups.

## Step 9: Release version 2, then break it and roll back

```bash
# Release v2 by changing the image tag
kubectl set image deployment/web nginx=nginx:1.27-alpine -n company-app
kubectl rollout status deployment/web -n company-app

# Set a bad tag on purpose
kubectl set image deployment/web nginx=nginx:does-not-exist -n company-app
kubectl rollout status deployment/web -n company-app --timeout=30s

# The old pods should still be serving
curl -H "Host: web.local" http://$IP/

# Roll back
kubectl rollout undo deployment/web -n company-app
kubectl rollout status deployment/web -n company-app
```

**What a user would have seen:** nothing. With the bad tag the new pods hit `ImagePullBackOff`, but the rolling update never removed the old healthy pods, so the app kept serving. The rollback restores the previous ReplicaSet (the previous pod template).

## Step 10 (optional): Change the ConfigMap

Environment variables are fixed when a pod starts, so editing the ConfigMap does **not** change running pods.

```bash
kubectl create configmap app-config -n company-app \
  --from-literal=APP_ENV=prod --from-literal=APP_MESSAGE=hellov2 \
  --dry-run=client -o yaml | kubectl apply -f -

kubectl exec -n company-app deploy/web -- env | grep APP_MESSAGE   # still the old value

kubectl rollout restart deployment/web -n company-app
kubectl rollout status deployment/web -n company-app

kubectl exec -n company-app deploy/web -- env | grep APP_MESSAGE   # now hellov2
```

Note: `rollout undo` does not revert a ConfigMap edit.

## Step 11: Rebuild everything from the YAML files

Update the files first if anything was changed by command (image tag, ConfigMap value), then delete the namespace and rebuild in one pass:

```bash
kubectl delete namespace company-app
kubectl apply -f 00-namespace.yaml
kubectl apply -f .
kubectl get all -n company-app
```

**Check:** all objects are back and the app answers again.

## What I learned from the project

- The whole app is described by 7 YAML files, so it is reproducible from Git alone.
- A bad release does not cause downtime when the rolling update keeps old pods until new ones are ready.
- ConfigMap changes need a pod restart to take effect when used as environment variables.
- A `ResourceQuota` plus `LimitRange` stops one namespace from consuming the whole cluster.
- Secrets must never contain real values in Git. This project uses a fake one for practice.

## Done when

Someone else, or future me, can rebuild the whole app from this repository alone: namespace, quota, config, secret, deployment, service, and ingress, plus this README explaining what each object does.

---

## Quick start

```bash
git clone https://github.com/<your-username>/k8s-labs.git
cd k8s-labs

# Create a cluster if you don't have one
kind create cluster

# Run any lab, for example lab 5
kubectl apply -f lab5/deploy.yaml

# Or deploy the whole final project
kubectl apply -f project/00-namespace.yaml
kubectl apply -f project/
```

## Cleanup

Each lab uses its own namespace or objects, so cleanup is short:

```bash
kubectl delete namespace practice labs company-app   # labs 2, 3 and the project
kubectl delete -f lab7/                              # lab 7
kind delete cluster                                  # remove the whole cluster
```

## Not covered in this course

ConfigMaps and Secrets (used in the final project) were studied from the official docs. Health probes, NetworkPolicy, persistent storage, and autoscaling are left for later study. Helm, Terraform, and CI/CD come after I can deploy, break, and fix this app without notes.

## References

- [kind documentation](https://kind.sigs.k8s.io/)
- [Kubernetes documentation](https://kubernetes.io/docs/)
- [ConfigMaps](https://kubernetes.io/docs/concepts/configuration/configmap/) and [Secrets](https://kubernetes.io/docs/concepts/configuration/secret/)

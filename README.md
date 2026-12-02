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
└── project/    # Final project: company app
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

## Troubleshooting notes

### Lab 7: 404 Not Found on both paths
- **Symptom:** `curl localhost:8080/a` and `/b` both returned the nginx `404 Not Found` page, even though the Ingress was created and `kubectl get ingress` listed it.
- **Checked:** pods and services in `lab-ingress` were healthy; the port-forward targeted the correct controller service.
- **Cause:** <fill in after confirming with `kubectl describe ingress paths -n lab-ingress`>
- **Fix:** <fill in what you changed>

## Final project: company app

A small web app deployed the way it would be at work, rebuildable from the YAML files alone.

| File | Object | Purpose |
|------|--------|---------|
| `00-namespace.yaml` | Namespace `company-app` | Isolates everything in the project |
| `01-limits.yaml` | ResourceQuota + LimitRange | Caps the namespace at 6 pods and sets default requests/limits |
| `02-configmap.yaml` | ConfigMap `app-config` | Non-secret settings (`APP_ENV`, `APP_MESSAGE`) |
| `03-secret.yaml` | Secret `app-secret` | Fake practice password (never commit real secrets) |
| `04-deployment.yaml` | Deployment `web` | 3 nginx replicas, config injected with `envFrom` |
| `05-service.yaml` | Service `web-svc` | ClusterIP in front of the pods (selector `app=web`) |
| `06-ingress.yaml` | Ingress `web-ingress` | Routes host `web.local` to `web-svc` |

### Deploy

```bash
cd project
kubectl apply -f 00-namespace.yaml
kubectl apply -f .
kubectl get all -n company-app
```

### Test

```bash
# Print the injected environment variables
kubectl exec -n company-app deploy/web -- env | grep -E "APP_|DB_"

# Reach the app through the Ingress (Host header, no hosts-file edit needed)
IP=$(kubectl get ingress web-ingress -n company-app -o jsonpath="{.status.loadBalancer.ingress[0].ip}")
curl -H "Host: web.local" http://$IP/
```

### Release and rollback

```bash
kubectl set image deployment/web nginx=nginx:1.27-alpine -n company-app
kubectl rollout status deployment/web -n company-app

# Bad tag on purpose, then recover
kubectl set image deployment/web nginx=nginx:does-not-exist -n company-app
kubectl rollout undo deployment/web -n company-app
```

With the bad tag, the new pods hit `ImagePullBackOff` while the old pods kept serving, so users saw no downtime.

### Config changes
Changing a ConfigMap does not update running pods, because environment variables are fixed when a pod starts. Pick up the new value with:

```bash
kubectl rollout restart deployment/web -n company-app
```

Note that `rollout undo` does not revert a ConfigMap edit.

### Rebuild from scratch

```bash
kubectl delete namespace company-app
kubectl apply -f 00-namespace.yaml
kubectl apply -f .
```

## Quick start

```bash
git clone https://github.com/<your-username>/k8s-labs.git
cd k8s-labs

# Create a cluster if you don't have one
kind create cluster

# Run any lab, for example lab 5
kubectl apply -f lab5/deploy.yaml
```

## Cleanup

Each lab uses its own namespace or objects, so cleanup is short:

```bash
kubectl delete namespace practice labs company-app   # labs 2, 3 and the project
kubectl delete -f lab7/                              # lab 7
kind delete cluster                                  # remove the whole cluster
```

## Not covered in this course

ConfigMaps and Secrets (used in the final project) were studied from the official docs. Health probes, NetworkPolicy, persistent storage, and autoscaling are left for later study.

## References

- [kind documentation](https://kind.sigs.k8s.io/)
- [Kubernetes documentation](https://kubernetes.io/docs/)

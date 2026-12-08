# Kubernetes Labs

Hands-on labs from the **Kubernetes Arabic Course** (30 videos), practiced on a local **kind** cluster on macOS. The repo has three parts:

1. **Core labs (1 to 7):** one lab per course topic, in playlist order.
2. **Final project:** a small company app that combines everything.
3. **Extra labs (A1 to A10):** practice on topics the playlist skips, such as ConfigMaps, probes, Jobs, and storage.

> These are personal practice exercises, not an official curriculum. All work was done on a local kind cluster, never on a work or production cluster. The manifests for each lab live in that lab's folder; this README describes them and does not repeat them.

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
├── kcheck.sh        # safety check used by the extra labs
├── hello/           # Dockerfile for the custom image used in Lab 1
├── lab1/ ... lab7/  # Core labs
├── project/         # Final project: company app (00 to 06 manifests)
└── extra/           # Extra labs A1 to A10
```

---

# Part 1: Core labs

| Lab | Course videos | Topic | What I practiced |
|-----|---------------|-------|------------------|
| 1 | 1-11 | Cluster, architecture and local images | Control plane and worker components, kind clusters and contexts, building a versioned image, loading it into kind, optional local registry |
| 2 | 12-14 | Namespaces, quotas and limits | Namespaces, `LimitRange` defaults, `ResourceQuota`, reading quota rejection errors |
| 3 | 15-16 | Labels, selectors and nodes | Equality and set-based selectors, relabeling live pods, node labels, `nodeSelector` |
| 4 | 17-19 | Pods and multi-container pods | Pod manifests, `exec` and `logs`, `restartPolicy`, sidecar sharing an `emptyDir` volume |
| 5 | 20-22 | Deployments and rollout strategies | Self-healing, rolling updates, history, rollback, `maxSurge` / `maxUnavailable`, scaling |
| 6 | 23-26 | Services and service types | ClusterIP, DNS names, selectors and endpoints, NodePort, LoadBalancer |
| 7 | 27-29 | Ingress | Path-based routing to two apps through one entry point, debugging a 404 |

### Lab 1: Cluster, architecture and local images
- Drew the cluster architecture from memory: API server, etcd, scheduler, controller manager, kubelet, kube-proxy, container runtime.
- Created and deleted a second kind cluster and switched between contexts.
- Built `hello-web:v1` (a version tag, never `latest`), loaded it with `kind load docker-image`, and ran it with `imagePullPolicy: IfNotPresent`.
- **Takeaway:** kind cannot see local Docker images until you load them into the cluster.

### Lab 2: Namespaces, quotas and limits
- Created a `practice` namespace and made it the default for the current context.
- A `LimitRange` gave default requests and limits to pods that set none.
- A `ResourceQuota` (4 pods, 1 CPU, 1Gi memory) rejected pods once the cap was reached.
- **Takeaway:** when a pod is rejected, the error names the object that rejected it.

### Lab 3: Labels, selectors and nodes
- Filtered pods with `-l` using `=`, `!=`, comma (AND), and `in (...)`.
- Changed a label on a running pod and watched selectors pick it up.
- Labeled a node and pinned a pod to it with `nodeSelector`; a wrong value left the pod `Pending`.
- **Takeaway:** labels and selectors are how Kubernetes objects find each other.

### Lab 4: Pods and multi-container pods
- Used `exec` and `logs`, and recreated pods from the same manifest.
- Killed PID 1 and watched the container restart because `restartPolicy` is `Always`.
- Built a pod with an app container and a sidecar sharing an `emptyDir` volume.
- **Takeaway:** containers that share storage or lifecycle belong in one pod; otherwise use separate pods.

### Lab 5: Deployments and rollout strategies
- A Deployment with 3 replicas recreated a deleted pod, unlike a bare pod.
- Did a rolling update, set a bad image tag (`ImagePullBackOff`), and rolled back with `rollout undo`.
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
- **Takeaway:** an Ingress object does nothing without a controller, and controllers behave differently. Check which one you have with `kubectl get ingressclass`.

**Troubleshooting: 404 Not Found on both paths**
- **Symptom:** `curl localhost:8080/a` and `/b` both returned the nginx 404 page, even though the Ingress existed and `kubectl get ingress` listed it.
- **Checked:** pods and services in `lab-ingress` were healthy, and the port-forward targeted the correct controller service.
- **Cause:** <fill in after confirming with `kubectl describe ingress paths -n lab-ingress`>
- **Fix:** <fill in what you changed>

---

# Part 2: Final project: Company App

Deploy a small web app on kind the way it would be done at work, using everything from the core labs. The goal: **anyone (including future me) can rebuild the whole app from this repository alone.**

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

Everything lives in the namespace company-app,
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
| `04-deployment.yaml` | Deployment `web` | 3 nginx replicas, label `app=web`, settings injected with `envFrom` |
| `05-service.yaml` | Service `web-svc` | Stable ClusterIP and DNS name in front of the pods |
| `06-ingress.yaml` | Ingress `web-ingress` | Routes host `web.local` to `web-svc` |

The numbered file names make `kubectl apply -f .` apply them in the right order.

## Steps

| Step | What I did | Check |
|------|-----------|-------|
| 1 | Created the project folder and the `company-app` namespace | `kubectl get namespace company-app` |
| 2 | Added a ResourceQuota (6 pods) and a LimitRange with default requests and limits | `kubectl describe quota app-quota -n company-app` |
| 3 | Created the ConfigMap `app-config` (read the ConfigMaps docs first, not in the playlist) | `kubectl get configmap app-config -n company-app -o yaml` |
| 4 | Created the Secret `app-secret` with a **fake** password | `kubectl get secret app-secret -n company-app` |
| 5 | Created the Deployment `web` (3 replicas) using `envFrom` for the ConfigMap and Secret | `kubectl get pods -n company-app` |
| 6 | Printed the environment variables from inside a pod | `kubectl exec -n company-app deploy/web -- env \| grep -E "APP_\|DB_"` |
| 7 | Created the ClusterIP Service `web-svc` and called it by DNS name from a temporary pod | `kubectl get endpoints web-svc -n company-app` |
| 8 | Created the Ingress `web-ingress` for host `web.local` and tested with a `Host` header | `curl -H "Host: web.local" http://<ingress-ip>/` |
| 9 | Released a new image tag, then set a bad tag on purpose and rolled back | `kubectl rollout status deployment/web -n company-app` |
| 10 | (Optional) Changed the ConfigMap and used `rollout restart` to pick it up | `kubectl exec -n company-app deploy/web -- env \| grep APP_MESSAGE` |
| 11 | Deleted the namespace and rebuilt everything from the files | `kubectl get all -n company-app` |

### Deploy

```bash
cd project
kubectl apply -f 00-namespace.yaml
kubectl apply -f .
kubectl get all -n company-app
```

### Test the Ingress

```bash
# With Cloud Provider KIND (the Ingress gets an IP)
IP=$(kubectl get ingress web-ingress -n company-app -o jsonpath="{.status.loadBalancer.ingress[0].ip}")
curl -H "Host: web.local" http://$IP/

# With a port-forward to the controller (adjust namespace and service to your cluster)
kubectl port-forward -n nginx-ingress svc/nginx-ingress 8080:80
curl -H "Host: web.local" http://localhost:8080/
```

### Release and rollback

```bash
kubectl set image deployment/web nginx=nginx:1.27-alpine -n company-app
kubectl rollout status deployment/web -n company-app

# Bad tag on purpose, then recover
kubectl set image deployment/web nginx=nginx:does-not-exist -n company-app
kubectl rollout undo deployment/web -n company-app
```

**What a user would have seen:** nothing. With the bad tag the new pods hit `ImagePullBackOff`, but the rolling update kept the old healthy pods, so the app kept serving. The rollback restores the previous ReplicaSet.

### Config changes
Changing a ConfigMap does not update running pods, because environment variables are fixed when a pod starts. Pick up the new value with `kubectl rollout restart deployment/web -n company-app`. Note that `rollout undo` does not revert a ConfigMap edit.

### Rebuild from scratch

```bash
kubectl delete namespace company-app
kubectl apply -f 00-namespace.yaml
kubectl apply -f .
```

> Ingress NGINX was retired by Kubernetes in March 2026 and gets no more fixes, so it is not recommended for new setups.

## What I learned from the project
- The whole app is described by 7 manifest files, so it is reproducible from Git alone.
- A bad release causes no downtime when the rolling update keeps old pods until new ones are ready.
- ConfigMap changes need a pod restart to take effect when used as environment variables.
- A `ResourceQuota` plus a `LimitRange` stops one namespace from consuming the whole cluster.
- Secrets must never hold real values in Git. This project uses a fake one for practice.

---

# Part 3: Extra labs (A1 to A10)

Ten extra labs for topics the playlist does not cover. ConfigMaps, Secrets, probes, Jobs, and PVCs are used in every real job.

Every extra lab follows the same pattern: **Step 0 safety check, numbered steps, a "Prove it" check, and a cleanup.** Each step also has a "Why and when" note explaining why the object or command exists and when to use it at work.

## Safety check

Every extra lab starts with Step 0. It runs `kcheck`, which prints `STOP` unless the current kubectl context is the kind cluster. It then creates a namespace used only by that lab, and every delete is limited to that namespace.

```bash
cd ~/k8s-labs && source kcheck.sh
```

Run this again in every new terminal. If Step 0 fails with `AlreadyExists`, run that lab's cleanup and repeat Step 0.

## Overview

| Lab | Topic | Namespace | When to do it |
|-----|-------|-----------|---------------|
| A1 | Fix broken pods | `lab-a1` | Now |
| A2 | ConfigMap and Secret | `lab-a2` | Now |
| A3 | Init container and the same-pod decision | `lab-a3` | Now |
| A4 | Requests, limits, OOMKilled | `lab-a4` | Now |
| A5 | Liveness and readiness probes | `lab-a5` | Now |
| A6 | Deployment: scale, break, roll back | `lab-a6` | After the Deployment videos |
| A7 | Service and DNS debugging | `lab-a7`, `lab-a7-client` | After the Service videos |
| A8 | Jobs and CronJobs | `lab-a8` | Now |
| A9 | Storage: emptyDir vs PersistentVolumeClaim | `lab-a9` | Now |
| A10 | Final challenge: fix a broken app | `lab-a10` | After A2, A6, A7 |

## A1: Fix broken pods
**Goal:** read the three most common pod failures and fix each one, using `get`, `describe`, and `logs`.

| Failure | Status seen | How to find the cause | Fix |
|---------|-------------|-----------------------|-----|
| Wrong image tag | `ErrImagePull`, then `ImagePullBackOff` | `kubectl describe pod`, read the Events at the bottom | `kubectl set image` to a valid tag |
| Container exits | `CrashLoopBackOff` | `kubectl logs` and `kubectl logs --previous`; the exit code in `describe` | Fix the command or the app |
| No node matches | `Pending` | `kubectl describe pod`, Events say no node matches the selector | Label a node, or fix the `nodeSelector` |

- **Takeaway:** `get` shows the status, `describe` explains why, and `logs` shows what the app said. Exit code 1 means an app error; 137 means the container was killed.

## A2: ConfigMap and Secret
**Goal:** keep settings out of the image, and see which kind of setting updates live.

- Created a ConfigMap and a Secret from literals and from a file.
- Decoded the Secret with `base64 --decode` to prove it is **encoded, not encrypted**.
- Used both in a pod as environment variables and as mounted files.
- **Predicted, then proved:** after changing the ConfigMap, the mounted **file** updated after about a minute, but the **env var** did not until the pod restarted.
- Deleted the ConfigMap and read the `CreateContainerConfigError` events.
- **Takeaway:** env vars are fixed at container start; mounted files refresh. In a Deployment, use `rollout restart` to re-read env vars.

## A3: Init container and the same-pod decision
**Goal:** use an init container, then practice choosing between one pod with many containers and separate pods.

- An init container prepared a web page in a shared `emptyDir` and finished before nginx started (status `Init:0/1` → `PodInitializing` → `Running`).
- Broke the init container on purpose: the pod showed `Init:Error` and `Init:CrashLoopBackOff`, and nginx never started. Logs come from `logs -c <init-name>`.
- Decision practice: web app and its database (separate), app plus log shipper (same pod), app plus localhost proxy (same pod), frontend and backend (separate), download config before start (init container).
- **Quick test:** if I delete one container, does the other become useless? Yes → same pod. No → separate pods.

## A4: Requests, limits, OOMKilled
**Goal:** see what happens when a container passes its memory limit, and when a pod asks for more than any node has.

- A container over its **memory limit** is killed: `OOMKilled`, exit code **137**. Over its CPU limit it is only slowed.
- A pod requesting 100 CPUs stayed `Pending` with `Insufficient cpu`. Fix: lower the request or add nodes.
- QoS classes: **Guaranteed** (requests equal limits, killed last), **Burstable** (some set), **BestEffort** (nothing set, killed first).
- **Takeaway:** always set requests and limits on real workloads, and use Guaranteed for databases and key services.

## A5: Liveness and readiness probes
**Goal:** see the difference between the two probes.

| Probe | Question it asks | If it fails |
|-------|------------------|-------------|
| Liveness | Is the app stuck? | The container is **restarted** |
| Readiness | Can this pod take traffic now? | The pod stays alive but is **removed from the Service endpoints** |

- The liveness lab showed `RESTARTS` going from 0 to 1 after the health file disappeared.
- The readiness lab showed a pod `Running` but `0/1` READY, with empty endpoints, because the probe path returned 404.
- Probe fields cannot be edited on a live pod, so recreate it (in a Deployment, edit the template).
- **Takeaway:** readiness matters during rolling updates, so users are never sent to pods that are not ready.

## A6: Deployment: scale, break, roll back
**Goal:** a Deployment keeps pods alive, updates them gradually, and goes back when an update is bad.

- Chain: Deployment → ReplicaSet → Pods. Scaled from 3 to 5 replicas.
- Deleted a pod and watched the ReplicaSet create a replacement (self-healing).
- Rolling update with `change-cause` annotations to label history; the old ReplicaSet is kept at 0 pods so rollback is fast.
- Bad image tag: new pods hit `ImagePullBackOff` while old pods kept serving. Fixed with `rollout undo`.
- `rollout restart` replaces pods one by one with no downtime, the standard way to make pods re-read a ConfigMap.

## A7: Service and DNS debugging
**Goal:** when a Service does not work, find out why with three commands, in order.

1. `kubectl get svc`: does the Service exist, and what is its selector?
2. `kubectl get endpoints`: does it see any pods?
3. `kubectl get pods --show-labels`: do the pod labels match the selector?

| Symptom | Cause | Fix |
|---------|-------|-----|
| Endpoints empty | Selector does not match pod labels | Fix the selector |
| Endpoints present, request fails | `targetPort` does not match the container port | Fix `targetPort` |
| `bad address` from another namespace | Short name used across namespaces | Use `service.namespace` |

- **DNS:** the short name works in the same namespace; from another namespace use `api.<namespace>`. The full form is `api.<namespace>.svc.cluster.local`.

## A8: Jobs and CronJobs
**Goal:** run work that finishes, instead of a server that runs forever.

- A **Job** runs until success and stops (migrations, imports, backups). A Deployment would restart a finished task.
- `completions: 6` with `parallelism: 2` runs 6 successful pods, 2 at a time.
- A failing Job retries with growing delays up to `backoffLimit` (default 6), then fails with `BackoffLimitExceeded`.
- A **CronJob** creates Jobs on a schedule (`*/1 * * * *` is every minute). Pause it with `suspend: true` instead of deleting it.

## A9: Storage: emptyDir vs PersistentVolumeClaim
**Goal:** prove that a PVC keeps data when the pod is deleted, and `emptyDir` does not.

- Checked the StorageClass first; kind has a default named `standard`.
- The PVC stayed `Pending` until the first pod used it, then became `Bound` with a PV created behind it.
- Deleted and recreated the pod: the PVC file kept both runs, the `emptyDir` file kept only the latest.
- Deleting the PVC also deleted the PV, because kind's reclaim policy is `Delete`. In production, use `Retain` for important data.
- **Rule:** must the data survive the pod? Yes → PVC. No → `emptyDir`.

## A10: Final challenge: fix a broken app
**Goal:** a Deployment `shop` with 2 pods `1/1` Running, reachable by a temporary pod through the Service. There are no steps to copy: only a broken file with 4 hidden bugs.

| # | Symptom | Command that showed it | Cause |
|---|---------|------------------------|-------|
| 1 | `apply` fails: selector does not match template labels | `kubectl apply` | Selector and pod label differ |
| 2 | `ErrImagePull` / `ImagePullBackOff` | `kubectl get pods`, `describe` | Image tag does not exist |
| 3 | `CreateContainerConfigError` | `kubectl describe pod` | The referenced ConfigMap is missing |
| 4 | Endpoints exist, request fails | `kubectl get endpoints`, test pod | Service `targetPort` is wrong |

- **Debug loop:** `get pods` (status?) → `describe` (why?) → `logs` (what did the app say?) → `get endpoints` (does the Service see pods?). Fix one bug at a time.
- **Prove the goal from the user's side** with a temporary pod calling the Service, not only from pod status.

---

## Quick start

```bash
git clone https://github.com/<your-username>/k8s-labs.git
cd k8s-labs

# Create a cluster if you don't have one
kind create cluster

# Run a core lab, for example lab 5
kubectl apply -f lab5/

# Deploy the whole final project
kubectl apply -f project/00-namespace.yaml
kubectl apply -f project/
```

## Cleanup

```bash
kubectl delete namespace practice labs company-app   # labs 2, 3 and the project
kubectl delete -f lab7/                              # lab 7
kubectl delete ns lab-a1 lab-a2 lab-a3 lab-a4 lab-a5 lab-a6 lab-a7 lab-a7-client lab-a8 lab-a9 lab-a10   # extra labs
kind delete cluster                                  # remove the whole cluster
```

## Next topics

NetworkPolicy, RBAC, Helm, autoscaling, and Ingress TLS. Terraform and CI/CD come after I can deploy, break, and fix an app without notes.

## Notes
- The extra labs' commands were written from the Kubernetes documentation and checked for syntax. If one fails, note the lab number and the full error.
- ConfigMaps and Secrets were not in the playlist; they were studied from the official docs and practiced in the final project and Lab A2.

## References
- [kind documentation](https://kind.sigs.k8s.io/)
- [Kubernetes documentation](https://kubernetes.io/docs/)
- [ConfigMaps](https://kubernetes.io/docs/concepts/configuration/configmap/) and [Secrets](https://kubernetes.io/docs/concepts/configuration/secret/)

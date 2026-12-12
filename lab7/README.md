# Lab 7 – Kubernetes Fundamentals and CI/CD

## Overview

In this lab, I used Kind to create a local Kubernetes cluster on my EC2 workstation. I deployed the Flask application from Lab 4 and worked with Kubernetes resources, scaling, health checks, RBAC, and GitHub Actions.

I used Kind instead of Amazon EKS because I wanted to avoid the additional cost of an EKS managed control plane.

## Environment and Tools

- AWS EC2 (Amazon Linux 2023)
- Docker
- Kind v0.24.0
- Kubernetes v1.31.0
- kubectl v1.31.1
- kubeconform v0.8.0
- GitHub Actions

## Week 9 – Kubernetes Fundamentals

### 1. Create the Kubernetes Cluster

I created a Kind cluster using the `kind-cluster.yaml` file.

The cluster had one control-plane node named `acs730-control-plane`. I also configured port mapping for port 30080 so I could access the application from my EC2 workstation.

### 2. Build the Docker Image

I reused the Flask application and Dockerfile from Lab 4.

First, I built the image:

```bash
docker build -t acs730-lab4:v1 lab4/
```

Then, I loaded the image into the Kind cluster:

```bash
kind load docker-image acs730-lab4:v1 --name acs730
```

### 3. Create Kubernetes Resources

I created the Kubernetes YAML files inside `lab7/k8s/`.

I created the following resources:

| Resource | What I used it for |
|---|---|
| Namespace | To keep Lab 7 resources separate |
| ConfigMap | To store application settings |
| Secret | To store the demo application token |
| Deployment | To run two application replicas |
| Service | To expose the application using NodePort |
| ServiceAccount | To create a separate deployment identity |
| Role | To define the permissions |
| RoleBinding | To connect the Role to the ServiceAccount |

### 4. Configure the Application

I created a ConfigMap with the following environment variables:

- `APP_ENV`
- `APP_GREETING`
- `LOG_LEVEL`

I also created a Secret for the `APP_TOKEN`.

In the Deployment, I used `envFrom` to load the ConfigMap values and `secretKeyRef` to load the Secret value.

### 5. Deploy and Test the Application

I configured the Deployment with two replicas and container port 8000.

I also added readiness and liveness probes using the `/healthz` endpoint.

The Service used NodePort 30080 to expose the application.

I tested both application endpoints:

```bash
curl http://localhost:30080/
curl http://localhost:30080/healthz
```

Both requests returned HTTP 200, and the health check showed that the application was working.

### 6. Test Scaling and Self-Healing

I started with two replicas and scaled the Deployment to four.

After that, I deleted one of the running pods. Kubernetes automatically created another pod to replace it.

Finally, I scaled the Deployment back to two replicas.

**Result:** Kubernetes replaced the deleted pod automatically and maintained the desired number of replicas.

### Week 9 Evidence

I saved the following files in `lab7/evidence/`:

- `week09-app-response.txt`
- `week09-kubectl-get-all.txt`
- `week09-scaling.txt`

---

## Week 10 – CI/CD and RBAC

### 1. Create GitHub Actions Workflows

I created two workflow files.

**`lab7-ci.yml` – Validation**

This workflow runs on GitHub-hosted Ubuntu. It checks out the repository, installs kubeconform, and validates the Kubernetes YAML files.

**`lab7-deploy.yml` – Deployment**

This workflow uses a self-hosted runner on my EC2 workstation. It builds the Docker image, loads it into Kind, applies the Kubernetes manifests, updates the application image, and checks the deployment.

### 2. Configure the Self-Hosted Runner

I installed and configured a GitHub Actions runner on my EC2 workstation.

After completing the configuration, I started it using:

```bash
./run.sh
```

The runner connected successfully to GitHub and displayed `Listening for Jobs`.

### 3. Configure RBAC

I created a ServiceAccount named `lab7-deployer` inside the `lab7` namespace.

I also created a Role and RoleBinding to control what this account could do.

I gave it permission to read and update Deployments, read ReplicaSets and Pods, manage Services and ConfigMaps, and perform rollbacks.

I did not give it permission to delete Deployments or read Secrets.

I checked the permissions using:

```bash
kubectl auth can-i patch deployments -n lab7 \
  --as=system:serviceaccount:lab7:lab7-deployer

kubectl auth can-i delete deployments -n lab7 \
  --as=system:serviceaccount:lab7:lab7-deployer
```

The first command returned `yes`, and the second returned `no`.

I also created a script named `mint-deployer-kubeconfig.sh` to generate a separate kubeconfig for the deployment account.

The generated file was saved outside my GitHub repository.

### 4. Test Deployment Failure and Rollback

To test rollback, I changed the Deployment image to an image tag that did not exist.

The rollout timed out because Kubernetes could not start the new image.

Then, I used the following command to restore the previous version:

```bash
kubectl rollout undo deployment/acs730-lab4 -n lab7
```

I checked the Deployment again and tested the application health endpoint.

**Result:** The rollback was successful. The Deployment returned to two available replicas, and the health endpoint returned:

```json
{"status":"ok","version":"v1"}
```

### Week 10 Evidence

I saved the following files in `lab7/evidence/`:

- `week10-rbac-permissions.txt`
- `week10-rollback.txt`
- `week10-final-cluster-state.txt`

---

## Experiments

### Experiment 1 – Scaling and Self-Healing

I increased the number of replicas from two to four. Then, I deleted one pod to check whether Kubernetes would replace it.

Kubernetes created a new pod automatically. After the test, I returned the Deployment to two replicas.

**Result:** The deleted pod was replaced automatically.

### Experiment 2 – Deployment Rollback

I changed the application image to an invalid tag to simulate a deployment failure.

The rollout failed, so I used `kubectl rollout undo` to restore the previous version.

**Result:** The previous version was restored successfully, and the application was working again.

---

## Validation

I used kubeconform to validate the Kubernetes manifests:

```bash
kubeconform -strict -summary lab7/k8s/
```

I also ran the lab checking script:

```bash
./scripts/check-lab.sh lab7
```

The checks showed:

- 11 passed
- 0 failed
- 0 missing

After updating the RBAC permissions for rollback, I applied the changes and verified the permissions again.

---

## Cleanup

After collecting the required evidence, I can remove the Kind cluster and unused Docker resources using:

```bash
kind delete cluster --name acs730
docker system prune -af
```

I will also stop and remove the self-hosted runner when I finish using it.

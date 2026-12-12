#!/usr/bin/env bash
set -euo pipefail

NAMESPACE="lab7"
SA="lab7-deployer"
OUTPUT="$HOME/.kube/lab7-deployer.config"

CONTEXT=$(kubectl config current-context)
CLUSTER=$(kubectl config view --minify -o jsonpath='{.contexts[0].context.cluster}')
SERVER=$(kubectl config view --raw --minify -o jsonpath='{.clusters[0].cluster.server}')
CA_DATA=$(kubectl config view --raw --minify -o jsonpath='{.clusters[0].cluster.certificate-authority-data}')
TOKEN=$(kubectl -n "$NAMESPACE" create token "$SA" --duration=24h)

mkdir -p "$HOME/.kube"
chmod 700 "$HOME/.kube"

cat > "$OUTPUT" <<KUBECONFIG
apiVersion: v1
kind: Config
clusters:
- name: $CLUSTER
  cluster:
    server: $SERVER
    certificate-authority-data: $CA_DATA
contexts:
- name: lab7-deployer
  context:
    cluster: $CLUSTER
    namespace: $NAMESPACE
    user: $SA
current-context: lab7-deployer
users:
- name: $SA
  user:
    token: $TOKEN
KUBECONFIG

chmod 600 "$OUTPUT"
echo "Created deployer kubeconfig: $OUTPUT"

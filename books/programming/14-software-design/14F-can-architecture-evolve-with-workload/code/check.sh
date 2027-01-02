#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
tmp=$(mktemp -d)
name=trace-lab
cleanup() {
  kind delete cluster --name "$name" >/dev/null 2>&1 || true
  rm -rf "$tmp"
}
trap cleanup EXIT
mkdir -p ../evidence
python3 --version
python3 place.py
kind version
kubectl version --client
docker version
export LAB_KUBECONFIG="$tmp/config"
kind create cluster --name "$name" --kubeconfig "$LAB_KUBECONFIG" --config ../data/kind.yaml \
  --image kindest/node:v1.32.2@sha256:f226345927d7e348497136874b6d207e0b32cc52154ad8323129352923a3142f \
  --wait 150s -v 2 2>&1 | tee ../evidence/cluster-start.log
kubectl --kubeconfig "$LAB_KUBECONFIG" get nodes -o wide | tee ../evidence/nodes.log
python3 replay.py

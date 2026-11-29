#!/bin/bash
# Configura Vault (modo Dev): kubernetes auth, secreto, politica y rol.
set -e
v() { kubectl -n juan-vault exec -i juan-vault-0 -- env VAULT_TOKEN=root vault "$@"; }

echo "== kubernetes auth =="
v auth enable kubernetes || true
v write auth/kubernetes/config kubernetes_host="https://kubernetes.default.svc:443"

echo "== secreto =="
API_KEY="${API_KEY:-juan-api-key-demo-4f9a}"
DB_PASSWORD="${DB_PASSWORD:-juan-db-pass-demo-7c21}"
v kv put secret/juan-app/config api_key="$API_KEY" db_user="juan_app" db_password="$DB_PASSWORD"

echo "== politica =="
printf 'path "secret/data/juan-app/config" {\n  capabilities = ["read"]\n}\n' | v policy write juan-app-policy -

echo "== rol =="
v write auth/kubernetes/role/juan-app-role \
  bound_service_account_names=juan-app-sa \
  bound_service_account_namespaces=juan-app \
  policies=juan-app-policy ttl=24h

echo "== namespace y ServiceAccounts =="
kubectl create namespace juan-app --dry-run=client -o yaml | kubectl apply -f -
kubectl -n juan-app create serviceaccount juan-app-sa --dry-run=client -o yaml | kubectl apply -f -
kubectl -n juan-app create serviceaccount juan-intruso-sa --dry-run=client -o yaml | kubectl apply -f -

echo "== comprobacion =="
v policy read juan-app-policy
v read auth/kubernetes/role/juan-app-role

#!/bin/bash
# Prueba de acceso: solo juan-app-sa puede usar el rol y leer su secreto.
VAULT=http://juan-vault.juan-vault.svc:8200
kubectl -n juan-vault exec -i juan-vault-0 -- env VAULT_TOKEN=root vault kv put secret/otro/secreto clave=otro-valor >/dev/null

INNER='
TOKEN=$(cat /var/run/secrets/kubernetes.io/serviceaccount/token)
RESP=$(curl -s -X POST -d "{\"jwt\":\"$TOKEN\",\"role\":\"juan-app-role\"}" '"$VAULT"'/v1/auth/kubernetes/login)
CT=$(echo "$RESP" | sed -n "s/.*\"client_token\":\"\([^\"]*\)\".*/\1/p")
if [ -z "$CT" ]; then echo "  login en Vault: DENEGADO"; exit 0; fi
echo "  login en Vault: OK"
for P in juan-app/config otro/secreto; do
  CODE=$(curl -s -o /dev/null -w "%{http_code}" -H "X-Vault-Token: $CT" '"$VAULT"'/v1/secret/data/$P)
  echo "  leer secret/$P: HTTP $CODE"
done
'
for SA in juan-app-sa juan-intruso-sa; do
  echo "== ServiceAccount: $SA =="
  kubectl -n juan-app delete pod "test-$SA" --ignore-not-found >/dev/null
  kubectl -n juan-app run "test-$SA" --restart=Never --image=curlimages/curl \
    --overrides="{\"spec\":{\"serviceAccountName\":\"$SA\"}}" --command -- sh -c "$INNER" >/dev/null
  kubectl -n juan-app wait --for=jsonpath='{.status.phase}'=Succeeded pod/"test-$SA" --timeout=90s >/dev/null
  kubectl -n juan-app logs "test-$SA"
  kubectl -n juan-app delete pod "test-$SA" >/dev/null
done

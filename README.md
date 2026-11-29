# vault-k8s

Autor: JuanCarlos61300

HashiCorp Vault desplegado en Kubernetes (k3s) con Helm, con el Vault Agent Injector habilitado, autenticación `kubernetes auth` y un secreto inyectado como archivo en un pod de nginx.

## Ficheros
- `values-vault.yaml`: valores de Helm (modo Dev, Agent Injector activado).
- `setup-vault.sh`: habilita kubernetes auth, crea el secreto, la política y el rol, y los ServiceAccounts.
- `juan-app-deployment.yaml`: nginx con las anotaciones de Vault para inyectar el secreto.
- `test-acceso.sh`: prueba de acceso (solo `juan-app-sa` puede leer el secreto).

## Despliegue
```bash
helm repo add hashicorp https://helm.releases.hashicorp.com
kubectl create namespace juan-vault
helm install juan-vault hashicorp/vault -n juan-vault -f values-vault.yaml
./setup-vault.sh
kubectl apply -f juan-app-deployment.yaml
```

## Comprobaciones
```bash
kubectl -n juan-app exec deploy/juan-app -c nginx -- cat /vault/secrets/config
kubectl -n juan-app get deploy juan-app -o yaml | grep -i "api-key" || echo "no aparece en el Deployment"
./test-acceso.sh
```

## Seguridad
- El valor del secreto no está en ningún manifiesto ni en un `Secret` de Kubernetes: solo la ruta en Vault.
- La política `juan-app-policy` solo permite leer `secret/data/juan-app/config`.
- El rol `juan-app-role` está ligado solo al ServiceAccount `juan-app-sa` del namespace `juan-app`.
- Vault corre en modo Dev: los datos están en memoria y se pierden si se reinicia el pod (se rehacen con `setup-vault.sh`).

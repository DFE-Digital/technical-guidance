#!/usr/bin/env bash

set -eu

CONFIG_FILE=${CONFIG_FILE:?Set CONFIG_FILE to the environment tfvars file}
NAMESPACE=$(jq -er '.namespace' "${CONFIG_FILE}")

echo Reset internal ingress
kubectl -n "${NAMESPACE}" apply -f "maintenance_page/manifests/${CONFIG}/ingress_internal_to_main.yml"

echo Delete temp ingress
kubectl -n "${NAMESPACE}" delete --ignore-not-found=true -f "maintenance_page/manifests/${CONFIG}/ingress_temp_to_main.yml"

echo Delete maintenance ingress
kubectl -n "${NAMESPACE}" delete --ignore-not-found=true -f "maintenance_page/manifests/${CONFIG}/ingress_maintenance.yml"

# Keep the maintenance app while any ingress in this namespace still uses it.
MAINTENANCE_SERVICE=$(awk '/^  name:/ {print $2; exit}' maintenance_page/manifests/maintenance/service_maintenance.yml)
USERS=$(kubectl -n "${NAMESPACE}" get ingress \
    -o jsonpath='{range .items[*]}{.metadata.name}{" "}{.spec.rules[*].http.paths[*].backend.service.name}{"\n"}{end}' \
    | awk -v svc="${MAINTENANCE_SERVICE}" '{for (i = 2; i <= NF; i++) if ($i == svc) {print $1; break}}')
if [ -n "${USERS}" ]; then
    echo Keep maintenance service and app: these ingresses still use them:
    echo "${USERS}"
    exit 0
fi

echo Delete maintenance service
kubectl -n "${NAMESPACE}" delete --ignore-not-found=true -f maintenance_page/manifests/maintenance/service_maintenance.yml

echo Update image tag
perl -p -e "s/#MAINTENANCE_IMAGE_TAG#/dummy-tag/" maintenance_page/manifests/maintenance/deployment_maintenance.yml.tmpl \
    > maintenance_page/manifests/maintenance/deployment_maintenance.yml

echo Delete maintenance app
kubectl -n "${NAMESPACE}" delete --ignore-not-found=true -f maintenance_page/manifests/maintenance/deployment_maintenance.yml

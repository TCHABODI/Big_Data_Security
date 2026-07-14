#!/bin/sh
# Vérifier que MinIO peut joindre Keycloak
echo "=== Test connexion Keycloak ==="
curl -s http://keycloak:8080/realms/bigdata-securite/.well-known/openid-configuration | grep -o '"issuer":"[^"]*"'

# Lister les politiques MinIO via l'API admin
echo "=== Politiques MinIO ==="
mc alias set myminio https://minio:9000 anfa-admin anfa-password-2026 --insecure 2>/dev/null
mc admin policy ls myminio --insecure 2>/dev/null
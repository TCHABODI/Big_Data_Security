#!/bin/sh
TOKEN=$(curl -s -X POST http://keycloak:8080/realms/bigdata-securite/protocol/openid-connect/token \
  -d client_id=minio-client \
  -d client_secret=NJtUnkzoL5qPu4BidWm4a4udIZZ3R1Z5 \
  -d username=testuser \
  -d password=Test1234 \
  -d grant_type=password | grep -o 'access_token":"[^"]*' | cut -d'"' -f3)

echo "TOKEN length: ${#TOKEN}"

curl -s --cacert /certs/ca.crt \
  "https://minio:9000?Action=AssumeRoleWithWebIdentity&Version=2011-06-15&WebIdentityToken=$TOKEN"
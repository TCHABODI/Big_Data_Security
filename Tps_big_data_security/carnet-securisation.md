# Carnet de sécurisation — LAB 1

**Nom et prénom :** TCHABODI Sadikou
**Date :** 11/07/2026

---

## Étape 2.1 — État du cluster et sauvegarde

### Informations relevées

| Élément | Valeur |
|---|---|
| Nom exact du service MinIO | `minio` |
| Port exposé côté hôte (API) | `9000` |
| Nom du volume de données MinIO | `seance-07_minio-data` |

### Justification

On sauvegarde le volume de données **avant** toute modification TLS parce que l'activation de TLS
redémarre le service MinIO. Un redémarrage avec une configuration incorrecte (mauvais nom de
fichier de certificat, mauvais CN) peut laisser MinIO dans un état dégradé ou inaccessible.
La sauvegarde garantit de pouvoir restaurer les données sans perte si la configuration échoue.

### Point de vérification

- [ ] `docker compose ps` montre tous les services `Up`
- [ ] L'archive `minio_data.tar.gz` existe et n'est pas vide

---

## Étape 2.2 — Test avant : interception de trafic

### Extrait lisible obtenu (capture_avant.pcap)

```
HEAD /anfa-streaming/test-interception HTTP/1.1
Authorization: AWS4-HMAC-SHA256 Credential=anfa-app-key/20260711/us-east-1/s3/aws4_request, ...
GET /anfa-streaming/?list-type=2&prefix=test-interception%2F&fetch-owner=false HTTP/1.1
<ListBucketResult><Name>anfa-streaming</Name><Prefix>test-interception/</Prefix>...
POST /anfa-streaming/?delete HTTP/1.1
```

### Catégorie STRIDE correspondante

**Information Disclosure** : les noms de bucket, les clés d'accès AWS et les données
circulent en clair sur le réseau Docker. N'importe quel conteneur du même réseau
peut les lire sans aucune autorisation.

---

## Étape 2.3 — Certificats et activation TLS

### Ce qui a été corrigé dans le différentiel fourni

Le différentiel du binôme ne montrait que la section `volumes`. Pour une configuration
TLS réellement fonctionnelle, il faut ajouter la variable d'environnement
`MINIO_SERVER_URL` en `https://` et s'assurer que les fichiers dans `~/certs` sont
nommés exactement `private.key` et `public.crt` (nommage attendu par MinIO), et non
`minio.key` et `minio.crt`. Le fichier de clé doit aussi avoir les permissions correctes.

MinIO ne renvoie pas d'erreur explicite au démarrage si les fichiers sont mal nommés :
il démarre en HTTP silencieusement. C'est pourquoi l'erreur n'est visible qu'au
moment du test `openssl s_client`.

### Limite du mTLS avec MinIO Community

MinIO Community Edition active le TLS côté serveur uniquement (le client fait confiance
au serveur). Il ne vérifie pas nativement le certificat client. Pour une architecture
Zero Trust complète, un reverse-proxy (nginx, Envoy) en frontal serait nécessaire.

### Point de vérification

- [ ] `Verify return code: 0 (ok)`

---

## Étape 2.4 — Intégration Keycloak

### Erreurs rencontrées et corrections

1. `invalid_grant: Account is not fully set up` — l'action requise `Update Password` était
   active sur le compte testuser. Supprimée dans Details → Required user actions.

2. `AccessDenied` sur AssumeRoleWithWebIdentity avec requête GET — MinIO 2025 exige
   une requête **POST** pour l'endpoint STS. Correction : `curl -X POST ... -d "Action=..."`.

3. `AccessDenied` malgré le token valide — le claim `aud` contenait `"account"` au lieu
   de `"minio-client"`. Correction : ajout d'un mapper **Audience** avec
   *Included Custom Audience = minio-client* dans `minio-client-dedicated`.

4. Le truststore Java ne contenait que notre CA locale, bloquant l'accès Maven Central.
   Correction : combinaison du truststore par défaut (`cacerts`) et de notre CA.

### Paramètre Keycloak correspondant et justification

**Direct Access Grants** est désactivé par défaut sur un client confidentiel parce que
ce flux (Resource Owner Password Credentials) expose le mot de passe utilisateur directement
au client, ce qui contredit le principe OIDC d'authentification déléguée. Il n'est
activé ici qu'à des fins de test en boucle fermée.

### Ce que prouve AssumeRoleWithWebIdentity

La simple configuration OIDC dans MinIO prouve que la configuration est syntaxiquement
correcte. `AssumeRoleWithWebIdentity` prouve que MinIO a effectivement contacté Keycloak,
validé la signature du JWT, et délivré des credentials temporaires — la chaîne de confiance
bout-en-bout fonctionne réellement.

### Point de vérification

- [x] `"access_token"` renvoyé par le curl Keycloak
- [x] `AccessKeyId` renvoyé par MinIO STS (via POST)

---

## Étape 2.5 — Test après : interception post-durcissement

### Comparaison avant/après

| Élément | Capture avant (2.2) | Capture après (2.5) |
|---|---|---|
| Nom du bucket | visible en clair | absent |
| Chaîne `test-interception` | visible | absente |
| En-têtes `AWS4-HMAC` | visibles | absents |
| `Credential=anfa-app-key` | visible | absent |

### Limite identifiée

TLS chiffre le contenu des paquets, mais pas les métadonnées de connexion :
adresse IP source et destination, taille des paquets et fréquence restent visibles.
Une analyse de trafic (traffic analysis) peut toujours inférer des comportements.

### Point de vérification

- [x] Le job TLS termine par `Ecriture terminee.`
- [x] `strings capture_apres.pcap` ne renvoie aucune chaîne lisible de la liste 2.2
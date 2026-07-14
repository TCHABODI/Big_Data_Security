# Rendu — Sécurité Big Data LAB 1

**Nom et prénom :** TCHABODI Sadikou
**Identifiant GitHub :** TCHABODI
**Date de soumission :** 11/07/2026

## Résumé

Durcissement du stockage distribué (MinIO) du cluster Cloud & Big Data existant :
activation TLS serveur avec CA locale, intégration OIDC via Keycloak 26, et
démonstration avant/après par interception de trafic réseau.

## Étapes principales

1. Sauvegarde du volume MinIO et état initial du cluster.
2. Interception du trafic Spark -> MinIO en clair (tcpdump).
3. Génération d'une CA locale et d'un certificat serveur pour MinIO.
4. Activation TLS sur MinIO et vérification `openssl s_client`.
5. Déploiement Keycloak 26, configuration realm + client OIDC + utilisateur test.
6. Connexion MinIO -> Keycloak et validation `AssumeRoleWithWebIdentity`.
7. Re-interception du même trafic après durcissement : données chiffrées.

## Captures

### État initial du cluster (2.1)
![Cluster Up](captures/cluster-ps.png)

### Trafic en clair — avant durcissement (2.2)
![Capture avant](captures/capture-avant-strings.png)

### Vérification TLS MinIO (2.3)
![TLS OK](captures/tls-verify-ok.png)

### Token Keycloak obtenu (2.4)
![Token Keycloak](captures/keycloak-token.png)

### AssumeRoleWithWebIdentity (2.4)
![STS MinIO](captures/minio-sts-access-key.png)

### Trafic chiffré — après durcissement (2.5)
![Capture après](captures/capture-apres-strings.png)

## Réflexion personnelle

Sans TLS, n'importe quel conteneur du réseau Docker peut lire les credentials AWS
et le contenu des buckets en interceptant le réseau — c'est la faille Information
Disclosure identifiée en Bloc 1. L'activation TLS + OIDC met fin à deux vecteurs
distincts : l'écoute passive du réseau (corrigée par TLS) et la gestion des identités
par credentials statiques partagés (corrigée par Keycloak/STS). La limite du
Community Edition (pas de mTLS natif) montre que la sécurité en profondeur
exige souvent plusieurs couches.

## Difficultés rencontrées

MinIO Community Edition renomme les fichiers attendus : `private.key` et `public.crt`
(pas les noms générés par openssl par défaut). Keycloak 26 exige un profil utilisateur
complet et le mot de passe non temporaire pour que le grant `password` réussisse.
Le truststore Java doit être copié sur le worker, pas seulement le master : c'est
l'executor sur le worker qui écrit réellement en S3A.
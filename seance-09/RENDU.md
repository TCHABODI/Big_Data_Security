# Rendu — Séance 9

**Nom et prénom :** TCHABODI Sadikou
**Identifiant GitHub :** TCHABODI
**Date de soumission :** 09/07/2026

## Résumé de la séance

Stack Prometheus/Grafana déployée via Docker Compose avec un exportateur métier
custom mesurant la fraîcheur des données Anfa. Les 4 cibles ont été vérifiées
dans Prometheus, le dashboard "Node Exporter Full" importé dans Grafana, et une
alerte configurée sur la métrique `time() - anfa_dernier_traitement_timestamp`.
La simulation d'une panne silencieuse (fichier sentinelle) a déclenché l'alerte
en moins de 70 secondes.

## Étapes principales

1. Déploiement de Prometheus, Node Exporter, cAdvisor, Grafana et d'un exportateur
   métier custom (fraîcheur des données Anfa).
2. Exploration des cibles Prometheus et premières requêtes PromQL.
3. Import du dashboard "Node Exporter Full" et construction d'un panneau custom.
4. Configuration d'une alerte Grafana sur la fraîcheur des données.
5. Simulation d'une panne silencieuse et observation du déclenchement de l'alerte.

## Captures d'écran

### Les 4 cibles Prometheus à l'état UP
![Targets](captures/prometheus-targets.png)

### Dashboard "Node Exporter Full" importé
![Node Exporter Dashboard](captures/grafana-node-exporter.png)

### Alerte à l'état Firing après panne simulée
![Alerte Firing](captures/grafana-alerte-firing.png)

## Réflexion personnelle

Cette séance répond directement à la situation d'Awa : son pipeline était en panne
silencieuse — les conteneurs tournaient, le CPU et la RAM semblaient normaux, mais
aucun traitement ne réussissait. La métrique de fraîcheur (`time() - dernier_succès`)
est la seule qui aurait détecté ce problème, car elle mesure le résultat métier et
non l'état technique de l'infrastructure. Sans cette métrique, Awa ne pouvait voir
la panne qu'en inspectant manuellement les données. Avec l'alerte configurée à 60s,
elle aurait été notifiée automatiquement en moins d'une minute.

## Difficultés rencontrées

Grafana 13 exige un contact point lors de la création d'une alerte ; le contact point
`empty` (fourni par défaut) a été utilisé pour la démonstration. L'intervalle
d'évaluation du groupe a dû être fixé à 10s (au lieu du défaut 10m) pour observer
le déclenchement en temps raisonnable.
# Plan de réalisation de la fondation Halfred

## Lot A — contrats et pilote hors réseau

1. Définir l'enveloppe d'action et l'approbation (schémas dans `contracts/`),
   les rôles et les transitions ; refuser toute action ou champ inconnu.
2. Faire un service d'actions minimal avec PostgreSQL : création de proposition,
   approbation liée à l'empreinte, expiration, rejet, journal et idempotence.
   Vérifier les droits côté serveur sur chaque transition.
3. Démo responsive à données fictives : file métier, détail de l'action exacte,
   approbation/refus et historique ; aucun connecteur réel.
4. Tests : injection dans l'entrée, changement après approbation, mauvais rôle,
   approbation par l'initiateur quand interdite, doublon, panne avant/après
   appel, arrêt d'urgence.

## Lot B — exploitation d'une instance cliente

1. Identité nominative et MFA via IdP existant, ou IdP dédié si nécessaire ; TLS
   et réseau privé. Chaque client a secrets, base, profil de modèle, sauvegarde
   et configuration isolés.
2. n8n limité à la collecte et aux tâches planifiées ; seuls les adaptateurs du
   service d'actions ont accès aux systèmes métier. Importer un seul workflow
   pilote, en observation.
3. Uptime Kuma par endpoints santé, audit Open WebUI au niveau métadonnées,
   mesures du service et alertes de jobs manqués ; sauvegarde puis restauration
   de preuve.
4. Essai avec données autorisées chez le client et validation de la politique de
   conservation. Aucun flux réel sans approbateur et procédure de retour
   arrière.

## Lot C — premier module actif

Choisir l'action et l'équipe avec l'entreprise. Par exemple, commencer par le
tri des courriels ; tester d'abord en observation, puis la transmission après
validation nominative. Ajouter le stock, les fournisseurs et la comptabilité
chacun après mesure. Les actions financières et les écritures restent hors
pilote.

## Lot D — extension Halfred

Comparer les besoins réels à OPA, Grafana et Langfuse. Ne centraliser chez
Halfred que les métadonnées de santé acceptées par les clients. Mettre en place
déploiement versionné, mises à jour, rotation de secrets, revue d'accès et
procédure d'incident réutilisables.

**Critères de sortie du premier pilote :** aucun chemin d'écriture hors
adaptateur, droits et contenu revalidés après approbation, refus sûr en panne,
journal permettant de reconstruire une décision, sauvegarde restaurée, mobile
testé, arrêt d'urgence exercé et alertes utiles. Les seuils de qualité du module
métier sont fixés avec le client avant activation.

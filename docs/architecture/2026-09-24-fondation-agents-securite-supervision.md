# Fondation Halfred : agents contrôlés et supervisables

**Statut : architecture cible, 24 septembre 2026.** Cette fondation est
générique et ne contient aucune donnée client. Elle prépare des instances
isolées par entreprise. La stack actuelle du template est une démo, pas cette
architecture de production. Chaque entreprise choisira ses modules et ses
règles.

## Résultat attendu pour les utilisateurs

Sur ordinateur ou mobile, l'employé voit quatre choses : les dossiers à traiter,
ce que l'agent propose, ce qui attend sa décision, et le résultat d'une action.
Chaque carte doit répondre en langage simple à **« d'où vient l'information, que
va-t-il se passer, qui a validé ? »**. Un lien mène aux pièces que le rôle de
l'employé peut consulter. Le chat Open WebUI reste l'entrée conversationnelle ;
il ne remplace pas le suivi des actions.

Le panneau administrateur Halfred montre l'état de l'instance, des connecteurs,
des workflows, du modèle, des sauvegardes et des refus de politique. Il
n'affiche pas par défaut le contenu des mails, pièces ou conversations client.
L'accès aux traces détaillées est ponctuel, nominatif et audité.

## Architecture par client

```mermaid
flowchart LR
  U[Employé ordinateur/mobile] --> ID[Identité nominative + MFA]
  ID --> CHAT[Open WebUI : dialogue]
  ID --> BIZ[Portail métier : file et approbations]
  CHAT --> AG[Hermes / agent, outils bornés]
  AG --> API[Service d'actions Halfred]
  N[n8n : déclencheurs et tâches] --> API
  API --> POL[Politique et contrôle des droits]
  POL --> DB[(Journal, propositions, approbations)]
  POL --> AD[Adaptateurs limités par source]
  AD --> SRC[Systèmes autorisés]
  DB --> BIZ
  API --> OBS[Mesures techniques et alertes]
  OBS --> ADM[Console admin Halfred]
```

Chaque client possède son runtime, ses comptes de service, ses secrets, sa base
et ses sauvegardes. La supervision multi-clients Halfred, si elle est décidée,
reçoit uniquement des indicateurs de santé et de version après accord du client
; les données métier restent dans son instance. Un accès de maintenance passe
par un canal privé à droits temporaires. Aucun tenant n'obtient un chemin réseau
ou un compte vers un autre.

## Règles d'action exécutées côté serveur

| Niveau                                      | Exemple                                                                            | Agent seul                                                        | Confirmation                                                                 |
| ------------------------------------------- | ---------------------------------------------------------------------------------- | ----------------------------------------------------------------- | ---------------------------------------------------------------------------- |
| 0. Observation                              | lire un export autorisé, calculer une alerte, résumer                              | oui, dans le périmètre du rôle et avec source datée               | aucune action externe                                                        |
| 1. Proposition                              | classer un mail, préparer une réponse, ouvrir un dossier interne                   | oui pour le brouillon ; une classification incertaine va en revue | revue selon sensibilité                                                      |
| 2. Effet externe limité                     | transférer ou envoyer un mail, publier, contacter un fournisseur                   | jamais                                                            | approbateur nommé, sur contenu exact                                         |
| 3. Effet financier, juridique ou destructif | commander, modifier la comptabilité, payer, signer, supprimer, exporter des données sensibles | jamais dans le pilote ; module dédié éventuel                     | décision métier explicite, souvent double contrôle, et connecteur spécifique |

Le serveur recalcule la permission à **chaque** action. L'agent ne peut ni
s'auto-approuver, ni choisir son approbateur, ni modifier une politique, ni
appeler une URL arbitraire. Une demande porte client, utilisateur initiateur,
type d'action, ressource, paramètres canoniques, source, horodatage et version
de politique. L'approbation est liée à l'empreinte de ces paramètres, au rôle de
l'approbateur et à une expiration. Éditer l'adresse d'envoi, la pièce jointe ou
le montant invalide cette approbation. L'exécution revalide les droits et la
fraîcheur, utilise une clé d'idempotence et journalise le résultat. En cas de
doute ou panne du contrôle, **refus et file humaine**.

La carte d'approbation affiche la vraie destination, les pièces jointes, les
données qui sortiront, l'action exacte et les sources, pas seulement un résumé
généré par le modèle. Les demandes d'un document ou d'un mail qui prétendent
changer ces règles restent des données non fiables.

## Enveloppe et journal communs

Les schémas dans `contracts/` définissent la forme initiale d'une proposition et
d'une décision. États :
`proposed → pending_approval → approved/rejected/expired → executing → succeeded/failed/unknown`.
`unknown` est nécessaire quand l'appel externe a peut-être réussi avant une
panne ; on vérifie auprès du système source avant tout rejeu. Le journal garde
acteur, horodatage UTC, ID de corrélation, source, transition, version de
politique et résultat. Les corps de mails et secrets n'y sont pas recopiés ; une
référence à une pièce chiffrée et soumise aux mêmes droits suffit. Définir avec
chaque client rétention et purge. Un journal en base seul ne doit pas être
décrit comme infalsifiable ; sauvegardes et export d'audit séparé restent
nécessaires.

## Interfaces

**Portail métier responsive** : vue « À valider », « En cours », « Terminés », «
Problèmes » ; cartes courtes, filtres par équipe, historique d'une décision,
bouton approuver/refuser/renvoyer, état après exécution. Les notifications
mobiles ne contiennent ni pièce ni détail client ; elles ouvrent le portail
après authentification. Pas de promesse de PWA hors ligne pour les approbations.
Chaque carte montre l'acte précis, sa source, sa destination, la décision
nominative et le résultat ; les détails techniques restent dans la console.
Le portail appelle le service d'actions, jamais n8n ou les connecteurs
directement.

**Console Halfred** : disponibilité, retard des jobs, connexions en échec, file
bloquée, refus de politique, redémarrages, dernière sauvegarde restaurée,
version et digest des composants, latence/erreurs du modèle et usage de
ressources. Afficher la tendance et l'impact (« 3 courriels en attente depuis 2
h ») plutôt que des traces brutes. Un arrêt d'urgence coupe les adaptateurs
d'écriture et met les workflows en mode observation ; il ne dépend pas d'une
instruction au modèle.

## Défense et exploitation

- Identité nominative, MFA, droits par rôle **et par donnée**, révocation
  rapide. Les droits Open WebUI protègent son interface ; le service d'actions
  et les connecteurs appliquent leurs propres contrôles.
- Réseau privé entre services. Open WebUI et le portail sont les seules
  interfaces utilisateur ; n8n, base, Hermes, moteur de modèle et interfaces
  d'administration ne sont pas publiés sur internet. Accès distant par réseau
  privé ou passerelle TLS/SSO validée ; règles qui refusent par défaut.
- Secrets distincts par client et par connecteur, jamais remis au modèle ;
  rotation, sauvegarde et inventaire. Aucun montage du socket Docker dans un
  tableau de bord.
- Sources externes marquées non fiables ; validation de schéma, filtrage des
  pièces, antivirus selon types autorisés, limites de taille, timeout, quotas,
  allowlist de destination et contrôle des sorties. Le modèle reçoit uniquement
  les documents autorisés pour l'utilisateur.
- Sauvegarde chiffrée hors machine, restauration testée, mises à jour à
  version/digest fixé, tests de régression et retour arrière. Sur une petite machine :
  mesurer mémoire et stockage avec le modèle local avant d'ajouter des services
  lourds.
- Alertes exploitables : instance indisponible, job non exécuté, sauvegarde
  absente, approbation bloquée, répétition d'échecs ou refus de politique ; pas
  de notification pour chaque appel normal.

## Choix de composants

| Fonction                 | Choix initial                                                        | Pourquoi / limite                                                                                                         |
| ------------------------ | -------------------------------------------------------------------- | ------------------------------------------------------------------------------------------------------------------------- |
| Conversation             | Open WebUI + Hermes déjà présents                                    | garder l'interface connue ; vérifier la version avant OIDC, RBAC et audit                                                 |
| Identité                 | SSO Microsoft/Google existant si disponible ; sinon authentik étudié | éviter un second annuaire si le client en possède un ; authentik ajoute une charge d'exploitation                         |
| Automatisations          | n8n, administré uniquement par l'exploitant                          | utile pour triggers et intégrations ; Community n'offre pas les Projects/RBAC nécessaires à une édition libre par équipes |
| Décision et approbations | service Halfred étroit + base PostgreSQL                             | source de vérité des politiques, demandes et transitions ; ne pas disperser les validations dans des workflows            |
| Politique                | règles versionnées simples au départ ; OPA si complexité réelle      | serveur refuse par défaut ; OPA est un moteur de décision possible, pas une obligation initiale                           |
| Santé                    | Uptime Kuma sur endpoints HTTP/heartbeat, sans socket Docker         | vue de disponibilité rapide ; ne remplace pas le journal métier                                                           |
| Mesures                  | métriques du service, puis Prometheus/Grafana si besoin              | utiles à l'exploitant, pas l'interface des employés                                                                       |
| Traces LLM               | OpenTelemetry minimal ; Langfuse à réévaluer                         | Langfuse self-host exige plusieurs stockages et peut enregistrer prompts et réponses sensibles                            |
| Accès distant            | VPN à droits fins, Tailscale candidat                                | accès mobile possible sans port public ; tester identité, règles et contrat client                                        |

Ne pas assembler tous ces projets au premier déploiement. Le portail métier, le
service d'actions, la base, un contrôle de disponibilité et le fournisseur
d'identité retenu constituent le premier lot. Grafana, Langfuse, OPA et une
console Halfred centralisée viennent seulement après mesure du besoin et du coût
d'exploitation.

## Décisions avant production

Confirmer pour chaque client : propriétaire de l'instance, hébergement, IdP,
mobiles autorisés, accès distant, règles et valideurs, destinations externes,
données sensibles, journalisation, rétention, sauvegarde, support et fenêtre de
maintenance. Choisir une seule action pilote ; tester en observation puis avec
approbation et révocation, panne avant/après exécution, doublon, changement du
brouillon, retrait du droit approbateur et arrêt d'urgence. Une campagne de
tests ne vaut pas audit de sécurité externe.

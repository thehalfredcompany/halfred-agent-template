# Isolation du runtime du template

## Décision

Le template ne doit pas monter le profil Hermes personnel de l'exploitant.
Chaque copie client prépare son propre `.runtime/hermes/`, ignoré par Git, et
monte ce répertoire dans le conteneur. Le script `setup.sh` reste l'unique point
d'entrée. Les ports et réseaux ne changent pas.

Ce changement protège les mémoires, skills et identifiants d'un autre agent
contre un partage involontaire. Il ne constitue ni une migration automatique
des profils existants, ni une validation de production. L'ancienne image Open
WebUI et le profil Ollama du template demandent une qualification séparée.

## Critères

- Aucun montage ni écriture vers `~/.hermes` dans le template actif.
- `.runtime/` est exclu de Git ; répertoire privé et fichiers créés avec umask
  restrictif.
- Configuration et persona fournis par le template au premier démarrage ; les
  mémoires locales persistantes ne sont pas réinitialisées à chaque démarrage.
- `docker compose config` et vérification statique de `setup.sh` passent.

## Retour arrière

Sur une instance existante, sauvegarder séparément le volume Open WebUI et le
profil Hermes avant tout essai. La migration de données Hermes se décide par
instance, sans copier automatiquement le profil personnel dans une copie client.

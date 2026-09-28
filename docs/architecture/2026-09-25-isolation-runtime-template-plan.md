# Plan — isolation du runtime du template

1. Déclarer `.runtime/` ignoré par Git.
2. Faire préparer `.runtime/hermes/` par `setup.sh`, avec droits privés et copie
   des seuls fichiers de base.
3. Monter ce chemin local dans le conteneur Hermes à la place du profil global.
4. Corriger les instructions du template pour décrire l'isolation et les limites
   de vérification.
5. Vérifier syntaxe shell, configuration Compose et diff, sans démarrer d'autre
   instance en parallèle.

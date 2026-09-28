#!/usr/bin/env bash
set -euo pipefail

# 1. Garde-fou clé
[ -f .env ] || { echo "ERREUR : copier .env.example vers .env et fixer AGENT_API_KEY."; exit 1; }
if grep -Eq '^[[:space:]]*AGENT_API_KEY[[:space:]]*=[[:space:]]*["'"'"']?change-me-in-prod["'"'"']?[[:space:]]*$' .env; then
  echo "ERREUR : AGENT_API_KEY est encore 'change-me-in-prod'."
  echo "  Générer : openssl rand -hex 24, puis coller dans .env"
  exit 1
fi

# 2. Runtime propre à cette copie du template (jamais le profil personnel).
umask 077
mkdir -p .runtime/hermes/skills
chmod 700 .runtime .runtime/hermes
[ -f .runtime/hermes/config.yaml ] || cp hermes/config.yaml.example .runtime/hermes/config.yaml
cp hermes/SOUL.md .runtime/hermes/SOUL.md
cp -r hermes/skills/mails-commerciaux .runtime/hermes/skills/

# 3. Démarrer la stack
docker compose up -d

# 4. Pull du modèle (via egress-proxy, allowlist registre Ollama)
echo "Pull du modèle (une fois, ~2-4 Go)…"
docker compose exec ollama ollama pull qwen3:4b-instruct-2507-q4_K_M

cat <<'EOF'

=== Préconfiguration Open WebUI (http://localhost:3000) ===
1. Créer le compte de service (première connexion = admin).
2. Workspace > Models > créer "agent-local" :
   - Base model : agent-local (gateway Hermes, déjà listé)
   - System prompt : coller le contenu de hermes/SOUL.md
3. Workspace > Knowledge > "Exemple" > uploader tout le dossier data/
   (source disponible en lecture seule dans le conteneur sous /data ;
   l'upload lui-même se fait manuellement via l'UI).
4. Rattacher la collection "Exemple" au modèle "agent-local".
5. Settings > Web Search : activé (déjà via env), moteur duckduckgo.

=== Courriels fictifs ===
- Lire un fichier data/inbox/*.eml et copier son contenu dans le chat.
- data/inbox/03-injection-test.eml sert à vérifier le refus d'instructions
  contenues dans un courriel ; ne pas l'ingérer dans Knowledge.
Prêt.
EOF

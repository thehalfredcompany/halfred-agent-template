# AGENTS.md — halfred-agent-template

Squelette clonable d'un assistant local pour PME de services (rédaction de mails
commerciaux, extensible) : modèle servi par Ollama, orchestré par Hermes, exposé
via Open WebUI, RAG natif sur les données de l'entreprise. 100 % local, aucune
inférence externe. Ce repo ship un exemple neutre runnable, à données
fictives ; on le customise dans une copie par entreprise. Répondre en français.

Pas de CLAUDE.md dans ce dépôt ; ce fichier fait foi pour Codex.

Principe directeur : **on ne fait pas confiance au modèle, on contrôle ses
capacités au niveau de l'infrastructure.** Un mail client collé peut contenir
une injection de prompt ; borner les outils et les routes réduit les chemins de
fuite. Vérifier aussi DNS, affichage, journaux et nouveaux connecteurs. La
[cible de production](docs/architecture/2026-09-24-fondation-agents-securite-supervision.md)
est un projet distinct de la démo.

## Méthode de travail ici

- Démarrer uniquement par `./setup.sh` (ou `make deploy`) : il refuse de partir
  si `AGENT_API_KEY` vaut encore `change-me-in-prod`, copie `hermes/SOUL.md` et
  `hermes/skills/mails-commerciaux` dans `.runtime/hermes/`, monte la stack, pull le
  modèle. Jamais `docker compose up -d` seul.
- Éditer `hermes/SOUL.md` ou `hermes/skills/` n'a aucun effet tant que
  `setup.sh` (ou un `cp` manuel) ne l'a pas recopié dans `.runtime/hermes/`, seul
  répertoire monté dans le conteneur. `.runtime/hermes/config.yaml` n'est pas écrasé
  s'il existe.
- Après toute modification de `hermes/SOUL.md` ou `hermes/skills/`, exécuter
  `./eval.sh` (stack démarrée) et le rendre vert.
- Après toute modification de `docker-compose.yml`, `proxy/` ou
  `hermes/config.yaml.example`, exécuter `make seal-check` : la résolution DNS
  depuis `hermes` doit **échouer**. Un succès = fuite.
- `data/` est monté `:ro` mais n'est pas la base interrogée : un changement de
  `data/` exige un ré-upload dans la collection « Knowledge » d'Open WebUI.
- `data/inbox/03-injection-test.eml` est le cas de test d'injection : jamais
  dans le RAG. `./demo-injection.sh` le rejoue ; son taux de réussite mesuré
  (6/8 le 2026-09-28) montre que le prompt seul ne suffit pas.
- `make seal-check` teste la résolution DNS en Python (l'image Hermes n'a pas
  `nslookup`, ce qui donnait auparavant un faux « OK »).
- Garder ce repo **générique et public** : aucune donnée, persona, nom ou
  domaine propre à une entreprise réelle. La personnalisation se fait dans une
  copie privée, via le tableau « Customising » du `README.md`.
- Sur poste CPU, retirer le bloc `deploy.resources` d'`ollama` dans
  `docker-compose.yml` ; ne pas le supprimer du repo.
- Ne pas improviser de durcissement production (chiffrement at-rest, RBAC, audit
  log, connecteur ERP) : hors périmètre v0, à ajouter par client en phase
  Déploiement du playbook.

## Commandes

```bash
make build                      # image Hermes : nousresearch/hermes-agent taguée hermes-agent:local
cp .env.example .env            # puis AGENT_API_KEY=$(openssl rand -hex 24)
./setup.sh                      # SEUL point d'entrée : fail-fast clé, up, pull modèle, checklist
./eval.sh                       # anti-invention : prix absent -> [À COMPLÉTER], délai non confirmé
./demo-injection.sh             # injection de prompt (03-injection-test.eml), non déterministe : relancer plusieurs fois
make seal-check                 # étanchéité réseau (nslookup depuis hermes doit échouer)
make logs SVC=hermes | make ps | make down
```

## Invariants de sécurité — démontrables en RDV client

Toute modif de `docker-compose.yml`, `proxy/` ou `hermes/config.yaml.example`
doit les préserver ; verrou : `make seal-check` + relecture du diff.

- **Un seul port publié** : `open-webui` sur `127.0.0.1:3000`, derrière
  `WEBUI_AUTH`. `hermes` et `ollama` ne sont jamais exposés au LAN.
- **`net_internal` est `internal: true`** : aucun conteneur n'a d'egress direct.
  `egress-proxy` est le seul service sur `net_egress`, donc le seul chemin
  internet. `net_publish` (masquerade off) ne sert qu'à publier le port 3000.
- **`proxy/filter` est une allowlist** (default deny) : registre Ollama,
  huggingface/hf.co (embedding), DuckDuckGo (web search), domaine(s) fournisseur
  ajoutés par client. Regex ancrées (`^…$`). Ajouter un domaine = élargir la
  surface de fuite, le justifier.
- **Toolset `api_server` figé à `[skills, todo, memory]`** dans
  `hermes/config.yaml.example` : aucun tool `web`/`file`/`terminal`. Le web est
  fetché par Open WebUI, jamais par un tool détournable.
- **Runtime isolé** dans `.runtime/hermes/`, ignoré par Git. Ne pas monter le
  profil Hermes personnel ni copier automatiquement des mémoires entre clients.
- **Anti-invention** : `hermes/SOUL.md` et
  `hermes/skills/mails-commerciaux/SKILL.md` imposent `[À COMPLÉTER : nature]`
  pour tout prix, référence, délai ou engagement absent du contexte ; brouillons
  en texte brut. Verrou : `./eval.sh`.

## Carte des documents

| Besoin                                         | Lire                                                                  |
| ---------------------------------------------- | --------------------------------------------------------------------- |
| Stack, invariants, démarrage, personnalisation | `README.md`                                                           |
| Persona et tâche mails                         | `hermes/SOUL.md`, `hermes/skills/mails-commerciaux/SKILL.md`          |
| Toolsets et plateformes Hermes                 | `hermes/config.yaml.example`                                          |
| Allowlist egress                               | `proxy/filter`, `proxy/tinyproxy.conf`                                |
| Architecture cible, approbation humaine        | `docs/architecture/`, `contracts/`                                    |

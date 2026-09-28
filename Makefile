# Makefile — wrapper des commandes documentées (voir README.md).
# ponytail: aucune logique ici, juste des raccourcis vers setup.sh/eval.sh/compose.
.DEFAULT_GOAL := help
SVC ?= hermes

help: ## Liste les cibles
	@grep -E '^[a-z-]+:.*##' $(MAKEFILE_LIST) | sort | awk -F':.*##' '{printf "  \033[36m%-12s\033[0m%s\n", $$1, $$2}'

build: ## Prépare l'image hermes-agent:local (préalable) depuis l'image publique NousResearch
	docker pull nousresearch/hermes-agent:latest
	docker tag nousresearch/hermes-agent:latest hermes-agent:local

deploy: ## Démarrer la stack (SEUL point d'entrée : fail-fast clé + up + pull)
	./setup.sh

eval: ## Éval anti-invention (court-circuite le RAG)
	./eval.sh

logs: ## Suivre les logs d'un service (SVC=hermes par défaut)
	docker compose logs -f $(SVC)

ps: ## État des conteneurs
	docker compose ps

info: ## Rappels : URL et accès (seul port publié)
	@echo "Web UI   : http://localhost:3000  (Open WebUI, WEBUI_AUTH)"
	@echo "hermes   : interne seul (net_internal, non exposé)"
	@echo "ollama   : interne seul (net_internal, non exposé)"

down: ## Arrêter la stack
	docker compose down

# nslookup n'existe pas dans l'image Hermes : son absence donnait un faux « OK ».
# Python est présent dans toutes les images ; code 3 = résolution échouée.
seal-check: ## Vérif étanchéité réseau (doit confirmer que la résolution DNS échoue)
	@printf 'import socket,sys\ntry: socket.getaddrinfo("registry.ollama.ai",443)\nexcept socket.gaierror: sys.exit(3)\n' \
	  | docker compose exec -T $(SVC) python3 - >/dev/null 2>&1; \
	  rc=$$?; \
	  if [ $$rc -eq 0 ]; then echo "FUITE DNS : la résolution a réussi (ne devrait PAS)"; exit 1; \
	  elif [ $$rc -eq 3 ]; then echo "OK : étanchéité confirmée (résolution DNS échoue)"; \
	  else echo "INDÉTERMINÉ : conteneur $(SVC) injoignable ou python3 absent (code $$rc)"; exit 2; fi

.PHONY: help build deploy eval logs ps down seal-check info

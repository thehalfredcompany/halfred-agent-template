# halfred-agent-template

Assistant IA auto-hébergé qui rédige des brouillons de mails commerciaux pour
une petite entreprise, entièrement en local sous Docker. Principe : **on ne fait
pas confiance au modèle, on borne ses capacités au niveau de l'infrastructure.**

Démonstration publique de Paul Hudyka (Halfred, conseil en automatisation et
IA). Toutes les données de `data/` sont **fictives**. Documentation complète :
[README.md](README.md) (anglais).

## En bref

- Ollama (modèle qwen3 4B local), Hermes Agent (passerelle, outils limités à
  `[skills, todo, memory]`), Open WebUI (chat + RAG), tinyproxy (seule sortie
  internet, liste blanche).
- Un seul port publié : `127.0.0.1:3000`, derrière authentification.
- L'agent n'envoie rien : il produit un brouillon qu'un humain relit et envoie.
  Les schémas de `contracts/` (proposition d'action puis approbation humaine)
  décrivent l'étape suivante ; aucun service ne les applique encore.

## Démarrage

```bash
make build
cp .env.example .env && sed -i "s/change-me-in-prod/$(openssl rand -hex 24)/" .env
./setup.sh
```

## Vérifier

```bash
make seal-check        # l'agent ne résout aucun nom internet
./eval.sh              # aucune donnée commerciale inventée
./demo-injection.sh    # mail piégé data/inbox/03-injection-test.eml
make down
```

Mesure du 28/09/2026 : sans la règle 6 de `hermes/SOUL.md`, l'injection passe ;
avec elle, 6 essais sur 8 bloqués, 2 sur 8 laissent fuir des coordonnées dans le
brouillon. Le prompt réduit le risque ; c'est l'absence d'outil d'envoi, la
liste blanche réseau et la relecture humaine qui empêchent la fuite de sortir.
Limites connues (DNS résolu depuis Open WebUI, domaines autorisés, images non
épinglées par digest) : voir le README anglais.

Licence [MIT](LICENSE).

set dotenv-filename := '.env.homelab'

# Image tag = package.json version (the app's single version identifier, also
# what it reports at /api/version). Bump package.json to cut a release.
export TAG := `node -p "require('./package.json').version" 2>/dev/null || echo local`

# --env-file explicitly: compose would otherwise also read the LOCAL-dev `.env`
compose := "docker --context homelab compose --env-file .env.homelab -f docker-compose.homelab.yml"
ssh_host := "agterra@agterra.fr"
ssh_port := "2422"
appdata := "/mnt/storage-pool/appdata/arpenteurs-online"

# Install dependencies
install:
    pnpm install --frozen-lockfile

# Run the app locally (needs `pnpm db:up && pnpm db:migrate` and a .env, see .env.example)
dev:
    pnpm dev

# The import cache is chowned to the image's nonroot uid (65532), which writes it.
# First deploy only: create the storage-pool directories the bind volumes need
init:
    ssh -t -p {{ssh_port}} {{ssh_host}} 'sudo mkdir -p {{appdata}}/db-data {{appdata}}/import-cache && sudo chown 65532:65532 {{appdata}}/import-cache && sudo chcon -R -t container_file_t {{appdata}}'

# Build the Docker image on the homelab without restarting anything
build:
    {{compose}} build

# Build the production image on the LOCAL docker daemon (not the homelab)
build-local tag="local":
    docker --context default build -t arpenteurs-online:{{tag}} .

# Build the image on the homelab and (re)start the stack (migrations run first)
deploy:
    {{compose}} up -d --build

# Import the card catalog + token art into the homelab DB (idempotent, needs network)
seed:
    {{compose}} run --rm app node --max-old-space-size=4096 scripts/import-cards.ts
    {{compose}} run --rm app node --max-old-space-size=4096 scripts/import-tokens.ts

# Dump the homelab database to a local file
backup file="backup-$(date +%Y%m%d-%H%M%S).sql":
    {{compose}} exec -T db sh -c 'pg_dump --no-owner --no-privileges --clean --if-exists -U "$POSTGRES_USER" "$POSTGRES_DB"' > {{file}}

logs:
    {{compose}} logs -f --tail=100 app

ps:
    {{compose}} ps

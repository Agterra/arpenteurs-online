# Thin aliases — the homelab deploy lives in the justfile (like the other
# homelab stacks), against docker-compose.homelab.yml + .env.homelab.

deploy:
	just deploy

seed-database:
	just seed

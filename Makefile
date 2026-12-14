LOGIN		= pkhienko
DATA_DIR	= /home/$(LOGIN)/data
COMPOSE		= docker compose -f srcs/docker-compose.yml -f srcs/docker-compose.bonus.yml
BACKUP_RUN	= $(COMPOSE) run --rm --no-deps -T backup
SNAPSHOT	?= latest
TAIL		?= 100

all:		up

help:
			@ printf '%s\n' \
				'Run make [target] [SERVICE=service] [TAIL=lines]' \
				'' \
				'Run make to build and start all seven services. Restic runs on demand.' \
				'' \
				'  up            Build and start the stack' \
				'  backup        Back up WordPress and MariaDB on demand' \
				'  backup-list   List Restic snapshots' \
				'  backup-restore  Export a snapshot to restore/ (default SNAPSHOT=latest)' \
				'  init          Prepare data directories and secrets' \
				'  build         Build images' \
				'  config        Validate the Compose configuration' \
				'  ps            List containers, including stopped ones' \
				'  logs          Show recent logs (default TAIL=100)' \
				'  follow        Stream logs (Ctrl+C to exit)' \
				'  shell         Open a shell (default SERVICE=wordpress)' \
				'  stop          Stop containers and keep them for restart' \
				'  restart       Restart existing containers' \
				'  down          Remove containers and the network' \
				'  clean         Also remove the Compose volumes' \
				'  fclean        Remove stack resources, local data and unused build cache' \
				'  re            Run fclean, then build and start the stack' \
				'' \
				'Set SERVICE for build, ps, logs, follow, shell, stop or restart.' \
				'  make logs SERVICE=wordpress TAIL=50' \
				'  make shell SERVICE=mariadb'

prepare:
			@ mkdir -p "$(DATA_DIR)/mariadb" "$(DATA_DIR)/wordpress"

init:		prepare
			@ bash srcs/requirements/tools/init_config.sh --bonus

up:			init
			@ $(COMPOSE) up -d --build

backup:
	@ bash srcs/requirements/tools/init_config.sh --backup
	@ $(COMPOSE) build backup
	@ $(BACKUP_RUN) backup

backup-list:
	@ $(COMPOSE) build backup
	@ $(BACKUP_RUN) snapshots

backup-restore:
	@ $(COMPOSE) build backup
	@ set -eu; \
		mkdir -p restore; \
		staged=$$(mktemp restore/inception.XXXXXXXX.partial); \
		archive=$${staged%.partial}.tar.gz; \
		trap 'rm -f -- "$$staged"' EXIT; \
		$(BACKUP_RUN) restore "$(SNAPSHOT)" > "$$staged"; \
		gzip -t "$$staged"; \
		mv -- "$$staged" "$$archive"; \
		trap - EXIT; \
		printf 'Saved %s\n' "$$archive"

build:
			@ $(COMPOSE) build $(SERVICE)

config:
			@ $(COMPOSE) config --quiet

ps:
			@ $(COMPOSE) ps --all $(SERVICE)

logs:
			@ $(COMPOSE) logs --tail="$(TAIL)" $(SERVICE)

follow:
			@ $(COMPOSE) logs --follow --tail="$(TAIL)" $(SERVICE)

shell:
			@ $(COMPOSE) exec $(or $(SERVICE),wordpress) /bin/sh

stop:
			@ $(COMPOSE) stop $(SERVICE)

restart:
			@ $(COMPOSE) restart $(SERVICE)

down:
			@ $(COMPOSE) down

clean:
			@ $(COMPOSE) --profile maintenance down -v

fclean:
			@ $(COMPOSE) --profile maintenance down --volumes --rmi all --remove-orphans
			@ sudo rm -rf -- "$(DATA_DIR)/mariadb" "$(DATA_DIR)/wordpress"
			@ docker builder prune --all --force
			@ docker buildx prune --all --force

re:			fclean
			@ $(MAKE) up

.PHONY: all help prepare init up backup backup-list backup-restore build config ps logs follow shell stop restart down clean fclean re

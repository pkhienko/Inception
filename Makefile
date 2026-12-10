LOGIN		= pkhienko
DATA_DIR	= /home/$(LOGIN)/data
COMPOSE		= docker compose -f srcs/docker-compose.yml
BONUS_COMPOSE	= $(COMPOSE) -f srcs/docker-compose.bonus.yml
BACKUP_RUN	= $(BONUS_COMPOSE) run --rm --no-deps -T backup
SNAPSHOT	?= latest
TAIL		?= 100

all:		up

help:
			@ printf '%s\n' \
				'Run make [target] [SERVICE=service] [TAIL=lines]' \
				'' \
				'Run make with no target to build and start the stack.' \
				'' \
				'  up            Build and start the stack' \
				'  bonus         Start the stack with the web, cache and FTP bonuses' \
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

init: prepare
			@ bash srcs/requirements/tools/init_config.sh

up:			init
			@ $(COMPOSE) up -d --build

bonus:		prepare
			@ bash srcs/requirements/tools/init_config.sh --bonus
			@ $(BONUS_COMPOSE) up -d --build

backup:
	@ bash srcs/requirements/tools/init_config.sh --backup
	@ $(BONUS_COMPOSE) build backup
	@ $(BACKUP_RUN) backup

backup-list:
	@ $(BONUS_COMPOSE) build backup
	@ $(BACKUP_RUN) snapshots

backup-restore:
	@ $(BONUS_COMPOSE) build backup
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
			@ $(if $(SERVICE),$(BONUS_COMPOSE),$(COMPOSE)) build $(SERVICE)

config:
			@ $(COMPOSE) config --quiet

ps:
			@ $(BONUS_COMPOSE) ps --all $(SERVICE)

logs:
			@ $(BONUS_COMPOSE) logs --tail="$(TAIL)" $(SERVICE)

follow:
			@ $(BONUS_COMPOSE) logs --follow --tail="$(TAIL)" $(SERVICE)

shell:
			@ $(BONUS_COMPOSE) exec $(or $(SERVICE),wordpress) /bin/sh

stop:
			@ $(BONUS_COMPOSE) stop $(SERVICE)

restart:
			@ $(BONUS_COMPOSE) restart $(SERVICE)

down:
			@ $(BONUS_COMPOSE) down

clean:
			@ $(BONUS_COMPOSE) --profile maintenance down -v

fclean:
			@ $(BONUS_COMPOSE) --profile maintenance down --volumes --rmi all --remove-orphans
			@ sudo rm -rf -- "$(DATA_DIR)/mariadb" "$(DATA_DIR)/wordpress"
			@ docker builder prune --all --force
			@ docker buildx prune --all --force

re:			fclean
			@ $(MAKE) up

.PHONY: all help prepare init up bonus backup backup-list backup-restore build config ps logs shell stop restart down clean fclean re

LOGIN		= pkhienko
DATA_DIR	= /home/$(LOGIN)/data
COMPOSE		= docker compose -f srcs/docker-compose.yml
TAIL		?= 100

all:		up

help:
			@ printf '%s\n' \
				'Run make [target] [SERVICE=service] [TAIL=lines]' \
				'' \
				'Run make with no target to build and start the stack.' \
				'' \
				'  up            Build and start the stack' \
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

init:
			@ mkdir -p "$(DATA_DIR)/mariadb" "$(DATA_DIR)/wordpress"
			@ bash srcs/requirements/tools/init_config.sh

up:			init
			@ $(COMPOSE) up -d --build

build:
			@ $(COMPOSE) build $(SERVICE)

config:
			@ $(COMPOSE) config --quiet

ps:
			@ $(COMPOSE) ps --all $(SERVICE)

logs:
			@ $(COMPOSE) logs --tail="$(TAIL)" $(SERVICE)

shell:
			@ $(COMPOSE) exec $(or $(SERVICE),wordpress) /bin/sh

stop:
			@ $(COMPOSE) stop $(SERVICE)

restart:
			@ $(COMPOSE) restart $(SERVICE)

down:
			@ $(COMPOSE) down

clean:
			@ $(COMPOSE) down -v

fclean:
			@ $(COMPOSE) down --volumes --rmi all --remove-orphans
			@ sudo rm -rf -- "$(DATA_DIR)/mariadb" "$(DATA_DIR)/wordpress"
			@ docker builder prune --all --force
			@ docker buildx prune --all --force

re:			fclean
			@ $(MAKE) up

.PHONY: all help init up build config ps logs shell stop restart down clean fclean re

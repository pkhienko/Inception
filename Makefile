LOGIN		= pkhienko
DATA_DIR	= /home/$(LOGIN)/data
COMPOSE		= docker compose -f srcs/docker-compose.yml -f srcs/docker-compose.bonus.yml
TAIL		?= 100

all:		up

help:
			@ printf '%s\n' \
				'Run make [target] [SERVICE=service] [TAIL=lines]' \
				'' \
				'Run make to start eight services. View traffic at https://goaccess.pkhienko.42.fr' \
				'' \
				'  up            Build and start the stack' \
				'  redis         Check Redis, WordPress object caching and hit counters' \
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
			@ test -f srcs/.env || cp srcs/.env.example srcs/.env
			@ mkdir -p "$(DATA_DIR)/mariadb" "$(DATA_DIR)/wordpress"

init:		prepare
			@ bash srcs/requirements/tools/init_config.sh

up:			init
			@ $(COMPOSE) up -d --build

redis:
	@ $(COMPOSE) exec -T redis redis-cli ping
	@ $(COMPOSE) exec -T wordpress wp redis status --allow-root
	@ $(COMPOSE) exec -T redis redis-cli INFO stats | grep -E '^keyspace_(hits|misses):'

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
			@ $(COMPOSE) down -v

fclean:
			@ $(COMPOSE) down --volumes --rmi all --remove-orphans
			@ sudo rm -rf -- "$(DATA_DIR)/mariadb" "$(DATA_DIR)/wordpress"
			@ docker builder prune --all --force
			@ docker buildx prune --all --force

re:			fclean
			@ $(MAKE) up

.PHONY: all help prepare init up redis build config ps logs follow shell stop restart down clean fclean re

-include .env

SHELL := /bin/bash

init: docker-init ## Initializes the project

docker-init: ## Initializes the docker network adapter and creates required directories
	@if [ "`docker network ls | grep obs-demo-net`" == "" ]; then docker network create obs-demo-net; else echo "Docker network already exists"; fi
	mkdir -p `grep 'MIMIR_HOME' .env | cut -d "=" -f 2`;
	mkdir -p `grep 'LOKI_HOME' .env | cut -d "=" -f 2`;

start: ## Starts the LGTM stack
	docker-compose up -d

stop: ## Stops the LGTM stack
	docker-compose down

help: ## Prints this help
	@echo 'Usage: make <target>'
	@echo ''
	@echo 'Valid targets:'
	@awk -F ':|##' '/^[^\t].+?:.*?##/ {\
	printf "\033[36m%-30s\033[0m %s\n", $$1, $$NF \
	}' $(MAKEFILE_LIST)
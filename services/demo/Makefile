-include .env
-include ./docker/kafka/.env
-include ./docker/postgres/.env

SHELL := /bin/bash

build: ## Builds this project [Default]
	mvn compile && mvn package -Dmaven.test.skip=true

check-deps: ## Checks the required dependencies
	@printf "checking for java ... ";
	@if [ "`which java`" != "" ]; then echo "found"; else echo "missing"; fi

	@printf "checking for maven ... ";
	@if [ "`which mvn`" != "" ]; then echo "found"; else echo "missing"; fi

	@printf "checking for docker ... ";
	@if [ "`which docker`" != "" ]; then echo "found"; else echo "missing"; fi

	@printf "checking for docker-compose ... ";
	@if [ "`which docker-compose`" != "" ]; then echo "found"; else echo "missing"; fi

	@printf "checking for docker permissions ... ";
	@if [ "`docker ps | grep 'CONTAINER'`" != "" ]; then echo "pass"; else echo "fail"; fi

	@printf "checking for terraform ... ";
	@if [ "`which terraform`" != "" ]; then echo "found"; else echo "missing"; fi

init: docker-init ## Initializes the project

docker-init: ## Initializes the docker network adapter and creates required directories
	@if [ "`docker network ls | grep obs-demo-net`" == "" ]; then docker network create obs-demo-net; else echo "Docker network already exists"; fi
	cd docker/kafka && mkdir -p `grep 'KAFKA_HOME' .env | cut -d "=" -f 2` && cd ../../ ;
	cd docker/postgres && mkdir -p `grep 'PG_HOME' .env | cut -d "=" -f 2` && cd ../../ ;

kafka-setup: ## Initializes the kafka topics
	docker exec -it kafka /bin/bash /opt/kafka/bin/kafka-topics.sh --create --if-not-exists --topic ${KAFKA_DEMO_TOPIC_NAME} --bootstrap-server ${KAFKA_HOST}:${KAFKA_PORT}

kafka-start: ## Starts the kafka docker service
	@export PWD=`pwd`
	@cd ${PWD}/docker/kafka; docker-compose up -d
	@cd ${PWD}

kafka-stop: ## Stops the kafka docker stack
	@export PWD=`pwd`;
	@cd ${PWD}/docker/kafka; docker-compose down;
	@cd ${PWD}

postgres-start: ## Starts the postgres docker service
	@export PWD=`pwd`
	@cd ${PWD}/docker/postgres; docker-compose up -d
	@cd ${PWD}

postgres-stop: ## Stops the postgres docker stack
	@export PWD=`pwd`;
	@cd ${PWD}/docker/postgres; docker-compose down;
	@cd ${PWD}

services-start: kafka-start postgres-start ## Starts the dependent docker services

services-stop: kafka-stop postgres-stop  ## Stops the dependent docker services

test: ## Runs the tests
	mvn test

container: clean build ## Builds the docker container for this project
	docker build -t obs-demo-service -f docker/app/Dockerfile .

clean: ## Cleans the project
	mvn clean

db-migrate: ## Runs migration for the clearing db
	mvn clean flyway:migrate -Dplugin.dependencies=org.postgresql:postgresql:42.7.2 -Dflyway.locations=filesystem:src/main/resources/db/migration -Dflyway.user=${PG_USER} -Dflyway.password=${PG_PASS} -Dflyway.url=jdbc:postgresql://${PG_HOST}:${PG_PORT}/${PG_DB}

terraform-init: ## Initializes terraform for observability deployment
	cd terraform && terraform init && cd ..

deploy-monitoring: ## Adds observability
	cd terraform && \
	terraform apply -auto-approve && \
	cd ..

dm: deploy-monitoring ## shorthand for deploy-monitoring

help: ## Prints this help
	@echo 'Usage: make <target>'
	@echo ''
	@echo 'Valid targets:'
	@awk -F ':|##' '/^[^\t].+?:.*?##/ {\
	printf "\033[36m%-30s\033[0m %s\n", $$1, $$NF \
	}' $(MAKEFILE_LIST)
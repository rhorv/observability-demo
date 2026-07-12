SHELL := /bin/bash

account: ## creates service account
	cd terraform && \
	terraform apply -auto-approve && \
	terraform output -raw grafana_token > ../../../data/obs-demo-service-sa.token && \
	cd ..

help: ## Prints this help
	@echo 'Usage: make <target>'
	@echo ''
	@echo 'Valid targets:'
	@awk -F ':|##' '/^[^\t].+?:.*?##/ {\
	printf "\033[36m%-30s\033[0m %s\n", $$1, $$NF \
	}' $(MAKEFILE_LIST)
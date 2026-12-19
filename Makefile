ENV ?= dev
TF   := terraform -chdir=terraform

.PHONY: up down test test-integration lint plan apply ip

up:
	docker compose up -d --build --wait

down:
	docker compose down -v

test:
	cd app && composer install -q && vendor/bin/phpunit --testsuite unit

test-integration: up
	cd app && APP_URL=http://localhost:8080 vendor/bin/phpunit --testsuite integration

lint:
	$(TF) fmt -check -recursive
	shellcheck scripts/*.sh

plan:
	$(TF) init -backend-config=environments/$(ENV).gcs.tfbackend -reconfigure
	$(TF) plan -var-file=environments/$(ENV).tfvars

apply:
	$(TF) apply -var-file=environments/$(ENV).tfvars

ip:
	./scripts/get-public-ip.sh $(ENV)

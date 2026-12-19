# DevOps Engineer App

A small PHP app running on Cloud Run behind a global load balancer, with Cloud SQL (MySQL), a GCS bucket for static files, Terraform for the infra and GitHub Actions for CI/CD.

The PHP part is deliberately tiny. The interesting bits are around it.

## Architecture

```
client
  |
  v
Global external LB (static IP)
  |-- /static/*  -> GCS backend bucket (Cloud CDN)
  `-- /*         -> serverless NEG -> Cloud Run
                                        nginx :8080 -> php-fpm :9000
                                                          |
                                                    /cloudsql socket
                                                          |
                                                 Cloud SQL MySQL 8.4
```

Cloud Run runs two containers in the same instance. Nginx is the ingress container: it serves `/static` from its own image and passes everything else to PHP-FPM over `127.0.0.1:9000`. The DB password comes from Secret Manager.

Cloud Run ingress is set to "internal and load balancer", so the `run.app` URL is not reachable from the internet. Everything goes through the LB.

## Repo layout

```
app/                  PHP code, PHPUnit tests
docker/php-fpm/       PHP-FPM image + pool config
docker/nginx/         nginx image + config template
docker-compose.yml    local stack (nginx, php-fpm, mysql)
terraform/bootstrap/  one-time setup: state bucket, Artifact Registry, CI identity
terraform/modules/    project, cloud_sql, static_bucket, cloud_run, load_balancer
terraform/            main stack, one state per environment
.github/workflows/    CI/CD
cloudbuild.yaml       optional Cloud Build config
scripts/              get-public-ip.sh
Makefile              shortcuts: make up, make test, make plan ENV=prod
```

## Run it locally

```bash
docker compose up --build
curl localhost:8080/health
# {"status":"ok","env":"local","database":"up"}
```

Tests:

```bash
cd app
composer install
vendor/bin/phpunit --testsuite unit
APP_URL=http://localhost:8080 vendor/bin/phpunit --testsuite integration
```

## Deploy to GCP

You need `gcloud`, Terraform >= 1.6 and an account allowed to create IAM resources in the project.

```bash
gcloud auth application-default login
```

### 1. Bootstrap (once per project)

Creates the Terraform state bucket, the Artifact Registry repo, the runtime service accounts and the Workload Identity Federation setup for GitHub. It can also create the project itself if `create_project = true`.

```bash
cd terraform/bootstrap
cp terraform.tfvars.example terraform.tfvars   # edit it
terraform init
terraform apply
```

This one keeps a local state on purpose (it creates the bucket the other state lives in). Keep the file somewhere safe, or migrate it to the bucket afterwards.

### 2. Configure GitHub

From the bootstrap outputs:

| Where | Name | Value |
|---|---|---|
| Secret | `GCP_WIF_PROVIDER` | `workload_identity_provider` output |
| Secret | `GCP_CI_SERVICE_ACCOUNT` | `ci_service_account` output |
| Variable | `GCP_PROJECT_ID` | your project id |
| Variable | `TF_STATE_BUCKET` | `tfstate_bucket` output |
| Variable | `GCP_REGION` | optional, defaults to `europe-west1` |
| Variable | `USE_CLOUD_BUILD` | optional, `true` to build on Cloud Build |

Then create two GitHub environments, `dev` and `prod`, each with a `DB_PASSWORD` secret. Add a required reviewer on `prod` so production deploys wait for an approval.

No service account key is created anywhere. GitHub gets a short-lived token through OIDC, and only this repository is allowed to use it.

### 3. Environment settings

`terraform/environments/dev.tfvars` and `prod.tfvars` hold what differs per environment (DB tier, HA, instance count...). The project id is not in there on purpose: a `-var-file` value beats `TF_VAR_*`, so CI could not override it. The static bucket name defaults to `<project>-devops-app-<env>-static`.

The state bucket name in `*.gcs.tfbackend` is overridden by CI, but fix it if you run Terraform by hand.

Project and DB password come from env vars:

```bash
export TF_VAR_project_id=my-project
export TF_VAR_db_password='...'   # never in a tfvars file
```

### 4. Deploy

Normally you just push to `main`. The pipeline:

1. runs unit tests, then integration tests against the compose stack
2. checks `terraform fmt` and `terraform validate`
3. builds both images, tags them with the commit SHA and pushes to Artifact Registry
4. runs `terraform apply` for dev, uploads static files to the bucket, smoke-tests `/health`
5. does the same for prod with the same images, after approval

Pull requests only run steps 1 and 2.

By hand, from `terraform/`:

```bash
terraform init -backend-config=environments/dev.gcs.tfbackend
terraform apply -var-file=environments/dev.tfvars \
  -var php_image=europe-west1-docker.pkg.dev/PROJECT/devops-app/php-fpm:TAG \
  -var nginx_image=europe-west1-docker.pkg.dev/PROJECT/devops-app/nginx:TAG
```

## Access the app

```bash
terraform output app_url
```

With no domain set, the app answers on `http://<lb-ip>`. For HTTPS, set `domain` in the tfvars, apply, and point an A record to the LB IP. The managed certificate goes active once DNS resolves (it can take 15 to 60 minutes).

## Get the public IP

```bash
./scripts/get-public-ip.sh dev
./scripts/get-public-ip.sh prod -p my-project -r europe-west1
```

It checks that gcloud is installed and logged in, that the Cloud Run service exists, then reads the LB static address. Only the IP goes to stdout, logs go to `logs/get-public-ip.log`.

Cloud Run itself has no dedicated IP. If no LB is found, the script resolves the `run.app` hostname and warns that this is a shared Google front-end address.

## Troubleshooting

| Symptom | Likely cause |
|---|---|
| `/health` returns 503, `database: down` | wrong password in Secret Manager, or the runtime SA is missing `roles/cloudsql.client` |
| LB returns 404 or a Google error page right after apply | new LBs take a few minutes to program. Wait, the smoke test retries for 10 minutes |
| `/static/...` returns 403 or 404 through the LB | static files not uploaded yet, or the bucket isn't public |
| SSL certificate stuck in `PROVISIONING` | DNS doesn't point to the LB IP yet |
| CI fails at `google-github-actions/auth` | wrong `GCP_WIF_PROVIDER`, or the repo name doesn't match the one given to bootstrap |
| `terraform apply` says the API is not enabled | run the bootstrap first, it enables the APIs |
| PHP can't see `DB_*` variables | PHP-FPM clears env vars by default. `clear_env = no` is set in `zz-app.conf` |
| Cloud Run revision fails to start | check logs: `gcloud run services logs read devops-app-dev --region europe-west1` |

## Problems I ran into

- Chicken and egg with images. Terraform needs an image to create Cloud Run, CI needs a registry to push to. I moved the registry, state bucket and CI identity into a separate bootstrap stack that runs once.
- Nginx and PHP-FPM in separate containers. FastCGI sends a file path, and nginx doesn't have the PHP files. Nginx only passes `/index.php`, with a hard-coded `SCRIPT_FILENAME` that points to the path inside the PHP image. It also means no other `.php` file can be executed.
- Container start order. Nginx must wait for PHP-FPM. Cloud Run handles this with `depends_on`, but only if the sidecar has a startup probe, so PHP-FPM got a TCP probe on 9000.
- Env vars missing in PHP. PHP-FPM drops the environment by default. Fixed with `clear_env = no`.
- Container Registry is gone. The brief mentions GCR, but it has been shut down. I used Artifact Registry.
- Reusable workflow permissions. The deploy workflow needs `id-token: write` for OIDC, and a called workflow can't get more than its caller grants. The caller jobs had to request it explicitly.
- "Public IP of Cloud Run". Cloud Run doesn't have one. The script returns the LB address instead, which is what clients actually hit.

## What I'd add for production

- Private IP for Cloud SQL with a Serverless VPC connector or Direct VPC egress, and drop the public IP
- Cloud Armor on the LB (rate limiting, OWASP rules)
- Uptime checks and alerting on 5xx rate and latency, a dashboard in Cloud Monitoring
- Binary Authorization and image scanning before deploy
- Separate projects per environment instead of one project with two stacks
- `terraform plan` posted as a comment on pull requests
- DB migrations as a step in the pipeline
- Secret rotation for the DB password, or IAM database authentication

## GCP docs I used

- Cloud Run sidecars: https://cloud.google.com/run/docs/deploying#sidecars
- Cloud Run secrets: https://cloud.google.com/run/docs/configuring/services/secrets
- Cloud SQL from Cloud Run: https://cloud.google.com/sql/docs/mysql/connect-run
- Cloud SQL backups and PITR: https://cloud.google.com/sql/docs/mysql/backup-recovery/backups
- LB with serverless NEGs: https://cloud.google.com/load-balancing/docs/https/setup-global-ext-https-serverless
- Cloud CDN with a bucket: https://cloud.google.com/cdn/docs/setting-up-cdn-with-bucket
- Workload Identity Federation for CI: https://cloud.google.com/iam/docs/workload-identity-federation-with-deployment-pipelines
- GCR to Artifact Registry: https://cloud.google.com/artifact-registry/docs/transition/transition-from-gcr
- GCS backend for Terraform: https://developer.hashicorp.com/terraform/language/backend/gcs

See also [dr.md](dr.md) for the disaster recovery plan and [extra.md](extra.md) for the extras.

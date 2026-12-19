# Extras

Things beyond the brief that I think are worth pointing out.

## Keyless CI

GitHub Actions authenticates to GCP with Workload Identity Federation. There's no service account JSON key in GitHub secrets, so there's nothing to leak or rotate. The provider only accepts tokens from this repository (`attribute_condition` in the bootstrap).

The CI service account has a list of scoped roles instead of Owner or Editor. It also doesn't get `projectIamAdmin`: project-level grants (like `cloudsql.client` for the runtime SA) are done once in the bootstrap by an admin.

## Build once, promote

Images are tagged with the commit SHA and built once. Dev and prod deploy exactly the same images, prod just waits for an approval on the GitHub environment. No `latest` tag anywhere, so a Terraform plan always shows which version is going out.

## Cloud Run only reachable through the LB

Ingress is `INGRESS_TRAFFIC_INTERNAL_LOAD_BALANCER`. The `run.app` URL refuses outside traffic, so you can't go around the LB (and later around Cloud Armor).

## Nginx only runs index.php

Nginx forwards a single path to PHP-FPM, `/index.php`, and returns 404 for any other `.php` URL. Even if someone manages to drop a PHP file in the image, nginx won't execute it. There's an integration test for this.

## Static files served by the CDN

`/static/*` is routed by the LB to a backend bucket with Cloud CDN on, so those requests never wake up a Cloud Run instance. Nginx can also serve the same files, which keeps local dev and a direct Cloud Run deploy working.

## Local stack mirrors production

`docker compose up` runs the same two images as Cloud Run plus MySQL. The integration tests in CI run against this stack, so nginx config and FastCGI wiring are tested on every PR, not only the PHP code.

## Small things

- `make up`, `make test`, `make plan ENV=prod`, `make ip` for daily use
- Dependabot for actions, composer, Docker base images and Terraform providers
- OPcache on with `validate_timestamps=0`, since code never changes inside a running container
- PHP-FPM and nginx log to stdout, so everything lands in Cloud Logging without an agent
- Artifact Registry cleanup policy keeps the last 20 images
- Cloud SQL Query Insights enabled
- LB request logging on
- The bash script prints only the IP on stdout so it can be used in other scripts: `curl http://$(./scripts/get-public-ip.sh dev)/health`

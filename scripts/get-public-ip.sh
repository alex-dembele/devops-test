#!/usr/bin/env bash
#
# Prints the public IP of the deployed app for an environment.
#
# Cloud Run has no IP of its own. Traffic comes in through the global load
# balancer, so the IP we want is the LB's static address. If there's no LB
# (e.g. someone deployed Cloud Run by hand), we fall back to resolving the
# run.app hostname, which gives a shared Google front-end IP.
#
# Usage:
#   ./scripts/get-public-ip.sh <dev|prod> [-p project] [-r region]
#
# Env vars: GCP_PROJECT_ID, GCP_REGION, APP_NAME (defaults below).
# Logs go to logs/get-public-ip.log. Only the IP is printed on stdout,
# so it can be used as: IP=$(./scripts/get-public-ip.sh dev)

set -Eeuo pipefail

APP_NAME="${APP_NAME:-devops-app}"
REGION="${GCP_REGION:-europe-west1}"
PROJECT="${GCP_PROJECT_ID:-}"

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
LOG_DIR="${LOG_DIR:-$SCRIPT_DIR/../logs}"
LOG_FILE="$LOG_DIR/get-public-ip.log"

log() {
  local level=$1; shift
  printf '%s [%s] %s\n' "$(date -u +%FT%TZ)" "$level" "$*" | tee -a "$LOG_FILE" >&2
}

die() {
  log ERROR "$*"
  exit 1
}

usage() {
  sed -n '3,16p' "$0" | sed 's/^# \{0,1\}//'
  exit "${1:-0}"
}

trap 'log ERROR "failed at line $LINENO: $BASH_COMMAND"' ERR

mkdir -p "$LOG_DIR"

# arguments

[[ $# -ge 1 ]] || usage 1
case "$1" in
  -h|--help) usage 0 ;;
  dev|prod) ENV=$1; shift ;;
  *) die "unknown environment '$1' (expected dev or prod)" ;;
esac

while getopts ":p:r:h" opt; do
  case $opt in
    p) PROJECT=$OPTARG ;;
    r) REGION=$OPTARG ;;
    h) usage 0 ;;
    *) die "bad option -$OPTARG" ;;
  esac
done

# sanity checks before calling the API

command -v gcloud >/dev/null || die "gcloud not found, install the Google Cloud SDK"

if [[ -z $(gcloud auth list --filter=status:ACTIVE --format='value(account)' 2>/dev/null) ]]; then
  die "no active gcloud account, run: gcloud auth login"
fi

if [[ -z $PROJECT ]]; then
  PROJECT=$(gcloud config get-value project 2>/dev/null || true)
fi
[[ -n $PROJECT ]] || die "no project set, use -p or GCP_PROJECT_ID"

SERVICE="$APP_NAME-$ENV"
ADDRESS="$APP_NAME-$ENV-ip"
log INFO "env=$ENV project=$PROJECT region=$REGION service=$SERVICE"

if ! url=$(gcloud run services describe "$SERVICE" --project "$PROJECT" --region "$REGION" \
    --format='value(status.url)' 2>>"$LOG_FILE"); then
  die "Cloud Run service $SERVICE not found in $PROJECT/$REGION"
fi
log INFO "service url: $url"

ip=$(gcloud compute addresses describe "$ADDRESS" --global --project "$PROJECT" \
  --format='value(address)' 2>>"$LOG_FILE" || true)

if [[ -n $ip ]]; then
  log INFO "load balancer ip: $ip"
else
  log WARN "no LB address $ADDRESS, resolving $url instead (shared Google IP)"
  host=${url#https://}
  ip=$(getent ahostsv4 "$host" | awk 'NR==1 {print $1}')
  [[ -n $ip ]] || die "could not resolve $host"
fi

echo "$ip"

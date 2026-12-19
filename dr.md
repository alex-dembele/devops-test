# Disaster recovery

## Targets

| | dev | prod |
|---|---|---|
| RPO (data loss we accept) | 24 h | 5 min |
| RTO (time to be back) | best effort | 1 h for a zone, 4 h for a region |

These are starting values. The real ones should come from the business, then the setup gets adjusted to match.

## What can fail and what covers it

The app tier is stateless. Cloud Run spreads instances across zones in the region, and the images are in Artifact Registry with the SHA tag, so any previous version can be redeployed. Nothing to back up there besides the code in git.

The state that matters:

| Data | Protection |
|---|---|
| MySQL | daily automated backups (7 kept), binary logs for point-in-time recovery (7 days). Prod runs `REGIONAL` (HA standby in another zone, automatic failover) |
| Static files | bucket versioning, and the source of truth is git anyway (CI re-uploads them) |
| Terraform state | GCS bucket with versioning, older versions can be restored |
| Secrets | Secret Manager keeps versions. The DB password is also a GitHub environment secret |
| Infra | everything is in Terraform, so it can be recreated in another region |

## Scenarios

### Bad deploy

Fastest fix: send traffic back to the previous revision.

```bash
gcloud run services update-traffic devops-app-prod --region europe-west1 \
  --to-revisions=PREVIOUS_REVISION=100
```

Then revert the commit on `main` so Terraform and the running service agree again.

### Data deleted or corrupted

Restore to a point in time just before the incident. This creates a new instance, it doesn't overwrite the current one:

```bash
gcloud sql instances clone devops-app-prod-mysql devops-app-prod-mysql-restore \
  --point-in-time '2026-01-15T10:00:00Z'
```

Check the data on the clone, then either copy the missing rows back or point the app at the clone (change the instance name in Terraform and apply).

### Zone outage

Nothing to do. Cloud Run moves to the other zones, Cloud SQL `REGIONAL` fails over on its own in about a minute. Expect a few errors during the failover.

### Region outage

This is the expensive one and it's manual:

1. Change `region` in `prod.tfvars` to the backup region (e.g. `europe-west4`).
2. Restore the latest backup into a new instance in that region, or promote a cross-region read replica if one was set up (see below).
3. Rebuild or copy the images to a registry in the new region.
4. `terraform apply`. The LB is global, so the IP stays the same and DNS doesn't change.

Without a cross-region replica, step 2 is what drives the RTO, and data since the last backup may be lost.

### Lost Terraform state

Restore an older version of the state object from the versioned bucket. In the worst case, `terraform import` the existing resources back.

## To go further

- Cross-region read replica of Cloud SQL, promoted during a regional outage. Brings the RPO for a region loss down to seconds.
- Export backups to a bucket in another region (`gcloud sql export`) on a schedule.
- Dual-region or multi-region bucket for static files.
- Restore drill every quarter, timed, to check the RTO is realistic.

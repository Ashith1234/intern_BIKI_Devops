# Operations & Security Runbook (BIKI FastAPI Pipeline)

> **Note:** All GCP commands, project IDs, and service accounts below use **dummy values** (`my-demo-project`, `biki-api`) and are **untested** because no live GCP account is attached.

---

## 1. Separate Build vs. Runtime Permissions (Least Privilege)

Never share a single admin service account between CI/CD builds and the running app.

| Identity (Dummy) | Scope | Allowed Roles (Least Privilege) | Explicitly Denied |
|---|---|---|---|
| `cb-builder@my-demo-project.iam.gserviceaccount.com` | **Build / CI-CD** (`cloudbuild_push.yaml`) | `roles/artifactregistry.writer`, `roles/run.admin`, `roles/iam.serviceAccountUser`, `roles/logging.logWriter` | Cannot read app runtime secrets unless explicitly needed at build time |
| `api-runtime@my-demo-project.iam.gserviceaccount.com` | **Runtime** (FastAPI container) | `roles/secretmanager.secretAccessor` (scoped to one secret only), `roles/logging.logWriter` | Cannot build images, cannot deploy services, cannot modify IAM |

---

## 2. Secret Access Without Stored Keys

* **Do NOT** store JSON service-account keys, `.env` files, or passwords in Git, Docker images, or Cloud Build substitutions.
* **CI/CD to GCP (Keyless Auth):** Use **Workload Identity Federation (OIDC)** between GitHub Actions and GCP so GitHub exchanges a short-lived token instead of a permanent key.
* **App Runtime Secrets:** Store secrets in **GCP Secret Manager** and inject them directly into the container at deploy time using `--set-secrets`:
  ```bash
  # Untested example command (dummy values)
  gcloud run deploy biki-api \
    --image="us-central1-docker.pkg.dev/my-demo-project/biki/biki-api:demo-a" \
    --service-account="api-runtime@my-demo-project.iam.gserviceaccount.com" \
    --set-secrets="APP_API_KEY=biki-api-key:latest" \
    --region="us-central1"
  ```
* The container reads `APP_API_KEY` from memory—no key file ever exists on disk.

---

## 3. Logging Query & Alert Threshold (Repeated `503`s)

### Cloud Logging Query (GCP Logs Explorer)
```text
resource.type="cloud_run_revision"
resource.labels.service_name="biki-api"
httpRequest.requestUrl:"/ready"
httpRequest.status=503
```

### Alert Policy Threshold
* **Metric:** Log-based count matching the query above.
* **Condition:** `>= 5` HTTP `503` responses on `/ready` within a **5-minute rolling window** (for 2 consecutive evaluation periods to avoid single-blip noise).
* **Action:** Notify the on-call channel (e.g., email/Slack), inspect the active release in `active_release.txt`, and roll back if needed via:
  ```bash
  ./gate.sh biki-demo-a [http://127.0.0.1:8080](http://127.0.0.1:8080)
  ```

---

## 4. Cleanup Steps

### Local Cleanup (Tested)
```bash
docker rm -f biki-demo-a biki-demo-b 2>/dev/null || true && docker rmi -f biki-api:demo-a biki-api:demo-b biki-api:latest 2>/dev/null || true && rm -f active_url.txt active_container.txt active_release.txt
```

### GCP Cleanup (Untested — Dummy Values)
```bash
gcloud run services delete biki-api --region="us-central1" --project="my-demo-project" --quiet
gcloud artifacts docker images delete "us-central1-docker.pkg.dev/my-demo-project/biki/biki-api:demo-a" --quiet
```

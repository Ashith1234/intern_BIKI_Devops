# BIKI DevOps Pipeline (FastAPI + Docker)

A complete local CI/CD pipeline simulating Google Cloud Build workflows (cloudbuild_pull.yaml and cloudbuild_push.yaml) with automated health checks, promotion gating, and rollback—built without Nginx using dynamic state files.

---

## 1. Folder Structure


* `script/` -> Shell scripts (`check_push.sh`, `check_pull.sh`, `gate.sh`, `demo.sh`)
* `txt/` -> Plain text state files (`active_url.txt`, `active_container.txt`, `active_release.txt`)
* `cloudbuild/` -> Cloud Build YAML files (`cloudbuild_push.yaml`, `cloudbuild_pull.yaml`)

---

## 2. Scripts & Their Roles (`script/`)

| Script | Role | What It Does |
|---|---|---|
| `script/check_push.sh` | Candidate Validator (Push) | Checks `.State.Running` via `docker inspect`, curls local `/health` and `/ready` (`200`). Blocks `gate.sh` if `/ready` returns `503`. |
| `script/gate.sh` | **Proxy / Traffic Switch & Rollback Gate** | Saves old state, updates `txt/active_url.txt`, `txt/active_container.txt`, and `txt/active_release.txt`, then runs `script/check_pull.sh` as a backup check. Rolls back all three files if it fails. |
| `script/check_pull.sh` | **Endpoint Health Check (Pull & Backup)** | Curls `/health` (`"status":"ok"`) and `/ready` (`200`) on the active URL passed to it (`$1`). Returns `exit 0` (pass) or `exit 1` (fail/rollback). |
| `script/demo.sh` | Local Pipeline Simulator | Parses and runs the bash steps straight from `cloudbuild/cloudbuild_push.yaml` and `cloudbuild/cloudbuild_pull.yaml` in sequence (`demo-a` healthy -> `demo-b` failing -> pull check). |

---

## 3. Cloud Build YAML Files (`cloudbuild/`)

* `cloudbuild/cloudbuild_pull.yaml` -> Triggered on Pull Requests / active health checks. Reads `txt/active_container.txt` and `txt/active_url.txt`, checks `.State.Running`, and runs `script/check_pull.sh`.
* `cloudbuild/cloudbuild_push.yaml` -> Triggered on Push / Merge to `main`. Builds `biki-api:<sha>`, starts `biki-<sha>`, and runs `script/check_push.sh`.

---

## 4. State Tracking `.txt` Files (`txt/`)

Instead of Nginx, the pipeline tracks the live deployment using three plain text files:

* `txt/active_url.txt` -> Live serving URL (e.g., `http://127.0.0.1:8080`)
* `txt/active_container.txt` -> Live Docker container name (e.g., `biki-demo-a`)
* `txt/active_release.txt` -> Live release / commit ID (e.g., `demo-a`)

---

## 5. GitHub Actions (`.github/workflows/main.yml`)

Detects `push` and `pull_request` events, authenticates to Google Cloud (Keyless / Workload Identity Federation in production), triggers Cloud Build, and blocks bad merges before release.

---

## 6. Pipeline Execution Flow

### Pull Request Flow

GitHub Actions (Pull Request trigger)
-> `cloudbuild/cloudbuild_pull.yaml`
-> Reads `txt/active_container.txt` and `txt/active_url.txt`
-> `script/check_pull.sh` (hits `/health` and `/ready` endpoint)
-> Exit `0` (healthy) / Exit `1` (failed)

### Push / Merge to `main` Flow

GitHub Actions (Push / Merge trigger)
-> `cloudbuild/cloudbuild_push.yaml`
-> Creates & starts container `biki-<commit_sha>` (with `RELEASE` and `DEMO_FAIL`)
-> `script/check_push.sh` (checks `.State.Running`, local `/health`, local `/ready == 200`)
-> `script/gate.sh` (backs up old state, updates `txt/*.txt` files to new container)
-> `script/check_pull.sh` (final backup / rollback endpoint check)
-> Pass: New container stays active | Fail: Rolls back `txt/*.txt` files to old container

---

## Related Documentation

* [DEMO_README.md](./DEMO_README.md) — How to run the local demo (`./script/demo.sh`)
* [RUNBOOK.md](./RUNBOOK.md) — IAM permissions, keyless secrets, `503` log query/alert, and cleanup

---

## AI Assistance Disclosure

I used my own logical thinking, experience, and skills to design the pipeline abstract, workflow, and pseudocode for the scripts.
- **Gemini:** Used to write, refine, and debug the final scripts based on the logic and pseudocode I built.
- **Claude:** Used to review and check the final output.

All final execution, container checks, rollback verification (`/ready` `503` handling), and log captures via `./script/demo.sh` were run and verified locally.

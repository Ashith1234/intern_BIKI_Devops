# Local Demo Guide (script/demo.sh)

This script simulates the full CI/CD pipeline locally without GCP credentials by executing the bash logic directly from cloudbuild/cloudbuild_push.yaml and cloudbuild/cloudbuild_pull.yaml.

## Environment Requirements

* **OS:** Ubuntu Linux (Bash shell + Docker installed).
* **Not for Windows:** These .sh scripts will not run natively in Windows Command Prompt or PowerShell. On Windows, use WSL (Ubuntu) or Git Bash with Docker Desktop.
* **Terminals Supported:** Standard Ubuntu terminal, VS Code integrated terminal (on Ubuntu/Linux), or Antigravity terminal (on Ubuntu/Linux).

## How to Run the Demo (All Steps in One Command)

```bash
cd ~/intern_BIKI_Devops && mkdir -p txt && chmod +x script/*.sh && ./script/demo.sh
```

## What You Will See

* **TEST 1 DEMO** -> Healthy push (demo-a, _DEMO_FAIL=0, port 8080) builds, passes checks, and updates txt/active_container.txt, txt/active_url.txt, and txt/active_release.txt.
* **TEST 2 DEMO** -> Failing push (demo-b, _DEMO_FAIL=1, port 8081) returns /ready HTTP 503, blocks script/gate.sh, deletes biki-demo-b, and keeps biki-demo-a live.
* **TEST 3 DEMO** -> Pull check verifies that biki-demo-a is still running and healthy on http://127.0.0.1:8080.

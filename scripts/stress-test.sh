#!/usr/bin/env bash
# =============================================================================
# stress-test.sh
# Purpose : Simulate sustained CPU load on an EC2 instance to validate
#           CloudWatch alarm and SNS notification pipeline.
# Target  : Amazon Linux 2023 (t2.micro or any EC2 instance)
# Usage   : chmod +x stress-test.sh && ./stress-test.sh
# =============================================================================

set -euo pipefail

# --- Configuration -----------------------------------------------------------
DURATION=900          # seconds — 15 min ensures two 5-min alarm periods fire
CPU_WORKERS=1         # 1 worker saturates a single vCPU (sufficient for t2.micro)
THRESHOLD=70          # mirrors the CloudWatch alarm threshold (informational)
# -----------------------------------------------------------------------------

log() { echo "[$(date '+%Y-%m-%d %H:%M:%S')] $*"; }

# Verify running on a supported distro with dnf
if ! command -v dnf &>/dev/null; then
  log "ERROR: dnf not found. This script targets Amazon Linux 2023."
  exit 1
fi

# Install stress if not already present
if ! command -v stress &>/dev/null; then
  log "Installing stress utility..."
  sudo dnf install -y stress --quiet
fi

log "Starting CPU stress test — ${CPU_WORKERS} worker(s) for ${DURATION}s"
log "CloudWatch alarm triggers after ~10 min of CPU > ${THRESHOLD}%"
log "Monitor: CloudWatch → Alarms → EC2-High-CPU-Alarm"

# Run stress in the foreground so the script exits cleanly when done
stress --cpu "${CPU_WORKERS}" --timeout "${DURATION}"

log "Stress test complete. Alarm should recover to OK within ~10 minutes."

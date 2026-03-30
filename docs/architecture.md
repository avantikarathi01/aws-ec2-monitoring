# System Architecture

## Overview

This system implements a **reactive observability pipeline** — it continuously evaluates infrastructure health and triggers automated responses when defined thresholds are breached. The design follows the standard observe → evaluate → alert pattern used in production cloud environments.

---

## Component Breakdown

### Amazon EC2
The monitored workload. A `t2.micro` instance running Amazon Linux 2023. No monitoring agent is installed — CloudWatch collects `CPUUtilization` directly from the hypervisor, making the metric collection zero-touch and tamper-resistant.

### Amazon CloudWatch
Acts as the metrics store and alarm engine. It:
- Ingests `CPUUtilization` at 5-minute granularity (standard resolution)
- Retains metric data for 15 months
- Evaluates the alarm condition on every new data point

### CloudWatch Alarm
The decision layer. Configured with a **2-of-2 evaluation window** to eliminate false positives from transient CPU spikes. The alarm only transitions to `ALARM` state after two consecutive 5-minute periods both exceed 70% — confirming a sustained overload condition rather than a momentary burst.

Three states are tracked:
| State | Meaning |
|---|---|
| `OK` | CPU within acceptable range |
| `ALARM` | Sustained threshold breach — action triggered |
| `INSUFFICIENT_DATA` | Not enough data points to evaluate (e.g., instance just started) |

### Amazon SNS
The notification delivery layer. CloudWatch publishes a structured message to the SNS topic on every state transition (`OK → ALARM` and `ALARM → OK`). SNS fans the message out to all confirmed subscribers — in this deployment, an email endpoint — within seconds.

---

## Alert Flow

```
EC2 hypervisor
    │  CPUUtilization (every 5 min)
    ▼
CloudWatch Metrics
    │  Alarm evaluates last 2 data points
    ▼
CloudWatch Alarm  ──── state: ALARM ────▶  SNS Topic (EC2-CPU-Alerts)
                                                │
                                                ▼
                                         Email Subscriber
```

Recovery follows the same path in reverse: when CPU drops below 70% for two consecutive periods, the alarm returns to `OK` and SNS delivers a recovery notification.

---

## Design Decisions

- **No CloudWatch Agent required** — `CPUUtilization` is a hypervisor-level metric, available by default for all EC2 instances with zero configuration.
- **IAM instance profile** — the EC2 instance authenticates to AWS APIs via a role-attached profile, eliminating the need for stored credentials.
- **Standard 5-minute resolution** — sufficient for sustained-load detection; sub-minute granularity would increase cost without improving alarm accuracy for this use case.
- **OKActions configured** — recovery notifications are sent alongside alarm notifications, giving full state-change visibility without requiring manual console checks.

---

## Planned Extension — Log Archival

A log archival pipeline using **CloudWatch Logs → Kinesis Data Firehose → S3** was designed but not deployed due to regional availability constraints. The extension would add durable, compressed log storage with lifecycle policies for cost-optimized retention.

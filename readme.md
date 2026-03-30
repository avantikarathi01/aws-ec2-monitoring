# AWS EC2 Monitoring & Alerting System

A production-grade cloud monitoring and automated alerting pipeline built on AWS. The system continuously monitors an EC2 instance's CPU utilization, detects sustained overload, and triggers automated email notifications — following real-world DevOps observability practices.

---

## Architecture

```
Amazon EC2 (t2.micro)
        │
        ▼
Amazon CloudWatch
  (Metrics collected every 5 min)
        │
        ▼
CloudWatch Alarm
  (CPU > 70% for 10 consecutive minutes)
        │
        ▼
Amazon SNS Topic
        │
        ▼
📧 Email Notification
```

---

## AWS Services Used

| Service | Role |
|---|---|
| Amazon EC2 | Virtual server being monitored |
| Amazon CloudWatch | Collects CPU metrics, evaluates alarm conditions |
| Amazon SNS | Delivers email alerts when alarm triggers |

---

## Features

- **Automated CPU monitoring** — CloudWatch collects `CPUUtilization` every 5 minutes with zero configuration on the instance
- **Sustained-threshold alerting** — alarm only fires after CPU exceeds 70% for two consecutive 5-minute periods (10 minutes total), preventing false positives from temporary spikes
- **Three alarm states** — `OK`, `ALARM`, and `INSUFFICIENT_DATA` for full visibility
- **Email notifications** — SNS delivers alerts within seconds of the alarm state change
- **IAM role-based access** — EC2 communicates with AWS services via an attached IAM role; no access keys or credentials stored on the instance
- **Least privilege security** — all IAM policies scoped to minimum required permissions
- **Region-consistent deployment** — all services deployed in the same AWS region

---

## CloudWatch Alarm Configuration

| Parameter | Value |
|---|---|
| Metric | `CPUUtilization` |
| Namespace | `AWS/EC2` |
| Statistic | Average |
| Threshold | > 70% |
| Period | 5 minutes |
| Evaluation periods | 2 of 2 |
| Total trigger duration | 10 minutes sustained |
| Missing data treatment | Treat as missing |
| Alarm action | Publish to SNS topic |

---

## EC2 Configuration

| Parameter | Value |
|---|---|
| Instance type | t2.micro (Free Tier eligible) |
| AMI | Amazon Linux 2023 |
| IAM role | `EC2-CloudWatch-Role` |
| SSH access | Port 22, restricted to specific IP |
| Outbound | All traffic (required for AWS API calls) |

---

## IAM Security Design

The EC2 instance uses an **IAM instance profile** instead of stored credentials. This means:

- No access keys are ever written to the instance
- Permissions are revokable centrally from the IAM console
- AWS rotates the temporary credentials automatically
- Follows AWS Well-Architected Framework security best practices

---

## How It Works — Step by Step

1. The EC2 instance runs its workload
2. AWS's hypervisor automatically collects `CPUUtilization` every 5 minutes
3. CloudWatch stores the metric data
4. The alarm evaluates the last 2 data points against the 70% threshold
5. If both data points exceed 70%, the alarm transitions to **ALARM** state
6. CloudWatch publishes a message to the SNS topic
7. SNS immediately delivers an email to all confirmed subscribers
8. When CPU drops back below 70% for two periods, the alarm returns to **OK** state and sends a recovery notification

---

## Testing & Validation

CPU load was simulated using the `stress` utility on the EC2 instance:

```bash
# Install stress tool
sudo dnf install stress -y

# Spike CPU to ~100% for 15 minutes
stress --cpu 1 --timeout 900
```

**Validated:**
- CloudWatch metric showed CPU spike to ~100%
- Alarm transitioned from `OK` → `ALARM` after 10 minutes
- SNS email notification received within seconds of alarm trigger
- Alarm recovered to `OK` state after stress test ended

---

## Regional Note — Log Archival

This project's monitoring and alerting pipeline is fully operational. A log archival extension using **Amazon Kinesis Data Firehose → S3** was planned but is not included in this deployment because Kinesis Data Firehose is not available in the selected AWS region.

The alerting architecture stands independently and represents the highest-priority component of any observability system. The log archival pipeline can be added in a supported region (e.g. `us-east-1`) as a future extension.

**Planned extension architecture:**

```
CloudWatch Logs
      │
      ▼
Subscription Filter
      │
      ▼
Kinesis Data Firehose
      │
      ▼
Amazon S3 (Private | GZIP compressed | Lifecycle rules)
```

---

## Project Structure

```
aws-ec2-monitoring/
├── README.md               ← This file
└── assets/
    └── architecture.png    ← Architecture diagram
```

---

## How to Reproduce This Project

**Prerequisites:** AWS account (Free Tier), local machine with SSH client

### 1 — Create IAM Role for EC2

1. IAM → Roles → Create role
2. Trusted entity: AWS service → EC2
3. Attach policy: `CloudWatchAgentServerPolicy`
4. Name: `EC2-CloudWatch-Role`

### 2 — Launch EC2 Instance

1. EC2 → Launch instances
2. AMI: Amazon Linux 2023, Instance type: t2.micro
3. Key pair: create new → download `.pem` file
4. Security group: SSH from your IP only
5. Advanced → IAM instance profile → `EC2-CloudWatch-Role`

### 3 — Create SNS Topic and Subscribe

1. SNS → Topics → Create topic → Standard → name: `EC2-CPU-Alerts`
2. Create subscription → Protocol: Email → enter your address
3. **Confirm the subscription link in the email you receive**

### 4 — Create CloudWatch Alarm

1. CloudWatch → Alarms → Create alarm
2. Metric: EC2 → Per-Instance Metrics → your instance → `CPUUtilization`
3. Period: 5 min, Statistic: Average, Threshold: > 70
4. Datapoints to alarm: 2 out of 2
5. Action: send notification to `EC2-CPU-Alerts`
6. Name: `EC2-High-CPU-Alarm`

### 5 — Test

```bash
chmod 400 monitoring-key.pem
ssh -i monitoring-key.pem ec2-user@<your-public-ip>
sudo dnf install stress -y
stress --cpu 1 --timeout 900
```

Check CloudWatch → wait ~10 minutes → alarm turns red → email arrives.

---

## Skills Demonstrated

- AWS cloud infrastructure provisioning
- CloudWatch metrics, alarms, and monitoring concepts
- SNS pub/sub notification architecture
- IAM roles and least-privilege access control
- EC2 configuration and security group management
- Production observability design patterns
- AWS Free Tier cost management

---

## Resume Description

> Designed and deployed a production-grade AWS EC2 monitoring and alerting system using CloudWatch and SNS. Built an automated observability pipeline with CPU-based alarms, configurable sustained-threshold detection, and real-time email notifications. Applied IAM least-privilege principles with role-based authentication and no stored credentials.
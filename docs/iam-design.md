# IAM Security Design

## Approach: Instance Profile over Static Credentials

The EC2 instance authenticates to AWS services exclusively via an **IAM instance profile** — no access keys, secret keys, or credentials files exist anywhere on the instance.

When the instance makes an AWS API call (e.g., publishing a CloudWatch metric), the AWS SDK automatically:
1. Queries the instance metadata service (IMDS) at `169.254.169.254`
2. Retrieves short-lived, automatically rotated credentials scoped to the attached role
3. Signs the API request with those credentials

This happens transparently — no credential management code is required in any script or application running on the instance.

---

## IAM Role: `EC2-CloudWatch-Role`

| Property | Value |
|---|---|
| Trusted entity | `ec2.amazonaws.com` |
| Attached policy | `CloudWatchAgentServerPolicy` (AWS managed) |
| Scope | Minimum permissions required for CloudWatch metric publishing |

The `CloudWatchAgentServerPolicy` grants permissions to:
- `cloudwatch:PutMetricData`
- `cloudwatch:GetMetricStatistics`
- `cloudwatch:ListMetrics`
- `ec2:DescribeTags` (for dimension enrichment)
- `logs:*` (for CloudWatch Logs agent, if extended)

---

## Why No Stored Credentials

| Risk | Static Keys | IAM Instance Profile |
|---|---|---|
| Credential exposure via `~/.aws/credentials` | ✅ Present | ❌ Not applicable |
| Rotation required | Manual | Automatic (AWS-managed) |
| Revocation | Delete key (delayed) | Detach role (immediate) |
| Audit trail | Limited | Full CloudTrail coverage |
| Compliance posture | Weaker | Aligns with CIS Benchmark |

Storing static credentials on an EC2 instance is a well-documented attack vector — any process running on the instance, or any attacker who gains shell access, can read `~/.aws/credentials`. Instance profiles eliminate this surface entirely.

---

## Least Privilege Enforcement

The role is scoped to only the permissions required for CloudWatch interaction. No `AdministratorAccess`, no `PowerUserAccess`, no wildcard resource ARNs beyond what the AWS managed policy defines. This follows the AWS Well-Architected Framework Security Pillar principle: *grant only the permissions required to perform a task*.

---

## Credential Rotation

AWS automatically rotates the temporary credentials attached to the instance profile every few hours. The rotation is transparent to any application using the AWS SDK — the SDK re-fetches credentials from IMDS before they expire. This eliminates the operational burden of manual key rotation and the security risk of long-lived credentials.

# Alarm Configuration Rationale

## Parameter Decisions

### Threshold: 70% CPU

70% is the standard production threshold for sustained CPU alerting on general-purpose instances. It provides:

- **Headroom before saturation** — a `t2.micro` at 70% CPU still has capacity to handle request bursts without queuing. At 90%+, latency degrades non-linearly.
- **Early warning** — alerts fire while the system is still responsive, giving operators time to act before user impact occurs.
- **T2 credit awareness** — `t2.micro` instances use a CPU credit model. Sustained usage above the baseline (10% for t2.micro) drains credits. 70% sustained is a strong signal that credits are depleting and the instance will soon be throttled.

A threshold of 90% would only alert after the instance is already degraded. A threshold of 50% would generate noise on any moderately loaded instance.

---

### Evaluation Periods: 2 of 2

The alarm requires **both** of the last two data points to exceed the threshold before transitioning to `ALARM` state.

This is a deliberate noise-reduction decision:

- A single spike to 80% CPU for 5 minutes is normal — a cron job, a deployment, a garbage collection cycle.
- Two consecutive periods above 70% (10 minutes total) indicates a **sustained overload condition** that warrants human attention or automated remediation.

Using `1 of 1` would cause the alarm to fire on every transient spike, leading to alert fatigue and ignored notifications — the failure mode that makes monitoring systems useless in practice.

---

### Period: 5 Minutes

5-minute granularity (standard resolution) is the default CloudWatch collection interval for EC2 metrics and requires no additional configuration or cost.

For this use case — detecting sustained CPU overload — 5-minute resolution is appropriate:

- Sub-minute resolution (1-second or 1-minute via detailed monitoring) adds cost and is unnecessary when the alarm condition requires 10 minutes of sustained breach to trigger.
- The 5-minute period aligns with the evaluation window, making the math straightforward: 2 periods × 5 minutes = 10 minutes of confirmed overload.

Detailed monitoring (1-minute resolution) would be warranted for latency-sensitive workloads where a 5-minute detection lag is unacceptable. For a CPU overload scenario, 10-minute detection is operationally sound.

---

### Missing Data Treatment: `missing`

When a data point is absent (e.g., the instance is stopped, or a metric delivery delay occurs), the alarm treats it as missing rather than `breaching` or `notBreaching`.

- `breaching` would cause false alarms when the instance is intentionally stopped.
- `notBreaching` would suppress alarms during genuine outages where metrics stop flowing.
- `missing` preserves the alarm's last known state and avoids both failure modes.

---

## Summary

| Parameter | Value | Rationale |
|---|---|---|
| Threshold | > 70% | Early warning with headroom; credit-aware for t2 |
| Period | 5 min | Standard resolution; cost-free; matches evaluation window |
| Evaluation periods | 2 of 2 | Eliminates transient spike false positives |
| Missing data | `missing` | Avoids false alarms on stopped instances |

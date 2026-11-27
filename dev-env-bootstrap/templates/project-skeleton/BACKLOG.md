# Deferred Edge-Case Backlog (`BACKLOG.md`)

During active milestone delivery, concentrate 80%+ verification budget on the unmocked primary happy path. Log speculative <0.01% catastrophe scenarios, fault-injection matrices, and post-MVP enhancements here with an owner and trigger condition rather than blocking core feature delivery.

| ID | Category | Description | Trigger Condition to Promote |
| --- | --- | --- | --- |
| `B-001` | Fault Recovery | Power loss or disk-full mid-write recovery rehearsal | Before production GA cutover |

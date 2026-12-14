# AWS Well-Architected patterns and anti-patterns (operations)

## Performance Efficiency
- Anti-pattern: a self-managed database on a single instance, with no way to scale reads.
- Anti-pattern: database CPU saturated by read queries while the web tier is idle.
- Pattern: Amazon RDS with a read replica for read-heavy workloads, so reads scale across servers.

## Reliability
- Pattern: a managed database with automated backups and a replica.

## Cost Optimization
- Pattern: right-size instances to match measured load.

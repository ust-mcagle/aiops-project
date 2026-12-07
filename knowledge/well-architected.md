# AWS Well-Architected patterns and anti-patterns

## Reliability
- Anti-pattern: web server, application and database on one instance (single point of failure).
- Pattern: separate tiers so each can fail, scale and recover independently.
- Pattern: use a managed database service with automated backups.

## Performance Efficiency
- Anti-pattern: a self-managed database on a single instance, with no way to scale reads.
- Anti-pattern: a database sharing CPU and memory with the web server.
- Pattern: Amazon RDS with a read replica for read-heavy workloads.
- Pattern: add indexes for common search queries instead of full table scans.

## Security
- Anti-pattern: a database reachable from the internet.
- Pattern: allow database traffic only from the web tier's security group.
- Anti-pattern: secrets stored in code or in the repository.

## Operational Excellence
- Pattern: define infrastructure as code and review changes before deploying.
- Pattern: monitor key metrics and alarm on them (CPU, latency, errors).

## Cost Optimization
- Pattern: right-size instances and remove resources that are not in use.

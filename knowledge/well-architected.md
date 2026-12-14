# AWS Well-Architected patterns and anti-patterns (code review)

## Reliability
- Anti-pattern: web server, application and database on one instance (single point of failure).
- Pattern: separate the web tier and the database tier onto their own instances so each can fail and recover independently.

## Security
- Anti-pattern: a database reachable from the internet.
- Pattern: allow database traffic only from the web tier's security group.
- Anti-pattern: secrets stored in code or in the repository.

## Operational Excellence
- Pattern: define infrastructure as code and review changes before deploying.
- Pattern: monitor key metrics and alarm on them (CPU, latency, errors).

## Cost Optimization
- Pattern: right-size instances and remove resources that are not in use.

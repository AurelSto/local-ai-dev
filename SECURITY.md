# Security Policy

## 1. Scope

This repository provides a local AI-assisted software
development environment using native Ollama inference,
Visual Studio Code, Continue, Python development tools,
and reusable configuration templates.

Its security responsibilities include:

- IDE privacy and telemetry configuration.
- Local inference client configuration.
- Workspace and extension trust.
- Safe use of AI-generated code and commands.
- Development-specific sensitive data exclusions.
- Development repository publication requirements.
- Development-specific security validation.

Shared inference services and RAG infrastructure are
maintained in [local-ai](https://github.com/AurelSto/local-ai).

Host infrastructure, network controls, Git authentication,
repository privacy and shared security validation are
maintained in [homelab](https://github.com/AurelSto/homelab).

See the central [Security Policy](https://github.com/AurelSto/homelab/blob/main/SECURITY.md)
for shared security responsibilities.

This repository does not replace the security policies
of the operating system, network, shared AI services,
or individual development projects.

Security guidance applies to the reference implementation
and should be reassessed for each deployment.

No formal security certification or independent
penetration-testing assurance is claimed.

## 2. Security Principles

The project follows these principles:

- Prefer local inference for development workloads.
- Apply least privilege to services and credentials.
- Restrict access to unauthenticated service endpoints.
- Separate reusable configuration from private data.
- Store authentication credentials outside Git.
- Review generated code before execution.
- Preserve working infrastructure during changes.
- Validate changes using reproducible procedures.
- Record unresolved limitations explicitly.

Security controls should be evaluated according to
their actual behavior rather than configuration
intent alone.

A successful functional test does not independently
establish that a deployment is secure.

## 3. Deployment Security

### 3.1 Local Inference

The reference Continue profiles communicate with
Ollama through a localhost endpoint.

Standalone installations should prefer loopback-only
API access where practical.

Shared deployments may require connectivity from
containers or explicitly authorized network clients.

The Ollama API does not provide authentication by
default. It must not be exposed directly to the
public internet without appropriate access controls.

### 3.2 Network Boundaries

The development environment depends on the security
of the shared inference backend and host infrastructure.

Review the configured API endpoints and ensure that
development clients communicate with the intended
local or explicitly authorized inference service.

Host firewall rules, service listening interfaces,
container connectivity and private network policies
are administered through the infrastructure and
shared AI service repositories.

Local connectivity and firewall inspection do not
independently establish external inaccessibility.

See:

- [ARCHITECTURE.md](ARCHITECTURE.md)
- [INSTALLATION.md](INSTALLATION.md)
- [Shared AI architecture](https://github.com/AurelSto/local-ai/blob/main/ARCHITECTURE.md)
- [Infrastructure security policy](https://github.com/AurelSto/homelab/blob/main/SECURITY.md)

## 4. Development Environment Security

### 4.1 Privacy Configuration

The reference configuration uses local AI models
and disables relevant cloud inference and telemetry
functionality.

These settings reduce external dependencies but do
not establish complete network isolation.

Operating system updates, extension updates, Git
operations and other application functionality may
still require external connectivity.

### 4.2 Workspace and Extension Trust

Preserve appropriate workspace trust protections.

Review unfamiliar repositories, extensions,
development tasks and debugging configurations
before granting trust or executing code.

A local inference backend does not protect against
malicious source code or unsafe extension behavior.

### 4.3 AI-Generated Code

Treat generated code and commands as untrusted
until reviewed and validated.

Do not provide unnecessary credentials or sensitive
configuration data to AI development tools.

Review proposed changes, dependencies, filesystem
operations and network activity before execution.

Detailed configuration and troubleshooting guidance
is maintained in the installation and troubleshooting
documents.

## 5. Credential Management

Authentication credentials must not be committed
to this repository or embedded in public examples.

Do not place tokens, passwords or private keys in
Continue configuration, model prompts, development
scripts, IDE settings or diagnostic output.

Use protected credential storage for Git authentication.
Do not grant AI tools unnecessary access to credentials
or credential retrieval commands.

An unlocked keyring must not be treated as an
isolation boundary between processes operating
under the same user account.

General Git credential configuration, migration,
validation, recovery and maintenance procedures
are maintained in the shared infrastructure repository.

See [Git Credential Management](https://github.com/AurelSto/homelab/blob/main/docs/security/git-credential-management.md).

## 6. Repository Security and Privacy

### 6.1 Sensitive Data Exclusions

Public repository contents must exclude:

- Authentication credentials and private keys.
- Private environment configuration.
- Application databases and private service data.
- Raw benchmark results and sensitive diagnostic logs.
- Private recovery archives and security audit records.
- Unnecessary personal and machine-specific information.
- Private prompts, conversations and AI session exports.
- Local model data and generated development artifacts
  that are not intended for publication.

Review reusable IDE and inference configuration
templates for embedded credentials and private paths.

Git ignore rules reduce accidental inclusion but
do not detect embedded secrets or remove previously
committed data.

### 6.2 Git Identity Privacy

Review author and committer identity configuration
before creating public commits.

Use an appropriate privacy-preserving publication
identity. General identity configuration and history
review procedures are maintained in the shared
infrastructure repository.

See [Git Privacy](https://github.com/AurelSto/homelab/blob/main/docs/security/git-privacy.md).

### 6.3 Historical Exposure

Removing sensitive material from the working tree
does not remove it from historical commits.

Historical findings require classification and
case-specific remediation under the shared security
policy. Revoke or rotate exposed credentials where
applicable.

History rewriting requires separate authorization
and recovery preparation.

See [Secret Scanning](https://github.com/AurelSto/homelab/blob/main/docs/security/secret-scanning.md)
and [Git Privacy](https://github.com/AurelSto/homelab/blob/main/docs/security/git-privacy.md).

## 7. Publication Requirements

Apply the shared repository publication controls
defined in the infrastructure security policy.

For this development repository, additionally verify:

1. The intended documentation, scripts and configuration
   template inventory.
2. Exclusion of private prompts, raw benchmark results,
   local environments, model data and sensitive logs.
3. Removal of unnecessary machine-specific paths
   and personal information from reusable examples.
4. Consistency between documented and exported IDE
   and inference configuration.
5. Relevant script syntax and configuration validation.
6. Accurate benchmark methodology and scoped results.
7. Documentation links and installation prerequisites.

Scan the current publication candidate and review
relevant reachable Git history using the shared
secret scanning methodology.

Review staged content and the intended remote
destination before publication.

Publication must stop when an unresolved sensitive
finding or material validation failure is identified.

Any accepted residual risk requires documented
authorization and a defined remediation boundary.

Previous successful scans do not replace fresh
review of newly created or modified publication files.

See [Secret Scanning](https://github.com/AurelSto/homelab/blob/main/docs/security/secret-scanning.md)
and [Security Validation](https://github.com/AurelSto/homelab/blob/main/docs/security/security-validation.md).

## 8. Security Validation

Development-specific security validation covers:

- IDE privacy and telemetry configuration.
- Continue inference endpoints and model profiles.
- Workspace trust and installed extension configuration.
- Development configuration template integrity.
- Sensitive data exclusions and publication inventory.
- Script and configuration validation.
- Preservation of the existing development environment.
- Explicit assessment of remaining limitations.

Shared infrastructure inspection, credential migration,
Git privacy review and historical secret scanning are
documented through the shared security framework.

Validation results are point-in-time observations.

Record prerequisites, scope, expected results,
observed results and limitations.

Private evidence must remain outside public
repositories. Public documentation should contain
sanitized methodology and scoped conclusions.

See the development validation procedures in
[INSTALLATION.md](INSTALLATION.md) and the shared
[Security Validation](https://github.com/AurelSto/homelab/blob/main/docs/security/security-validation.md)
guide.

## 9. Known Limitations

The reference development implementation does not
establish:

- Complete offline operation of every application.
- Complete absence of external extension communication.
- Safety of arbitrary AI-generated code.
- Isolation from malicious code or extensions running
  under the same user account.
- Exhaustive detection of sensitive information.
- Successful clean installation on every supported
  platform or deployment configuration.

The reference workspace trust configuration requires
installation-specific review.

Configuration inspection does not independently
establish runtime network isolation.

Shared infrastructure and authentication limitations,
including external reachability, container isolation,
private network access policies, credential persistence
and recovery assurance, remain documented in the
[Infrastructure Security Policy](https://github.com/AurelSto/homelab/blob/main/SECURITY.md)
and [Security Validation](https://github.com/AurelSto/homelab/blob/main/docs/security/security-validation.md).

Security validation must distinguish implemented
controls, observed behavior, accepted residual risks
and deferred verification.

These limitations should not be interpreted as
evidence that the corresponding risks are absent.

## 10. Reporting Security Issues

Avoid publishing exploitable details, credentials
or private infrastructure information in public
issues, pull requests or discussion threads.

If private vulnerability reporting is available
for the repository, use that mechanism.

Otherwise, contact the repository maintainer
through an available private communication channel.

A useful report should include:

- Affected component and software version.
- Relevant deployment prerequisites.
- A concise description of the issue.
- Expected and observed behavior.
- Potential security impact.
- Sanitized reproduction information.
- Suggested mitigation, where available.

Do not include live authentication tokens,
private keys or unnecessary personal information.

If a credential has been exposed, prioritize
appropriate revocation or rotation rather than
waiting for a documentation update.

No guaranteed response time or formal security
support agreement is established by this policy.

## 11. Maintenance

Repeat relevant development security checks:

- Before publishing repository changes.
- After IDE or extension updates.
- After modifying Continue configuration.
- After changing model profiles or inference endpoints.
- After changing workspace trust settings.
- After modifying development scripts or dependencies.
- After discovering a new security finding.

Reassess shared security requirements when
authentication, network access policies or inference
service deployment boundaries change.

Reassess previously accepted risks when their
underlying assumptions or deployment conditions
change.

Security automation should complement, rather than
replace, manual review and risk assessment.

Shared maintenance guidance is maintained in the
[Infrastructure Security Policy](https://github.com/AurelSto/homelab/blob/main/SECURITY.md).

## 12. Related Documentation

| Document | Purpose |
|---|---|
| [README.md](README.md) | Project overview |
| [ARCHITECTURE.md](ARCHITECTURE.md) | Architecture and security boundaries |
| [INSTALLATION.md](INSTALLATION.md) | Deployment and configuration procedures |
| [BENCHMARKS.md](BENCHMARKS.md) | Performance methodology and results |
| [TROUBLESHOOTING.md](TROUBLESHOOTING.md) | Diagnostics and recovery |
| [CHANGELOG.md](CHANGELOG.md) | Project implementation history |

### Shared security documentation

| Document | Purpose |
|---|---|
| [Infrastructure Security Policy](https://github.com/AurelSto/homelab/blob/main/SECURITY.md) | Shared security requirements |
| [Git Credential Management](https://github.com/AurelSto/homelab/blob/main/docs/security/git-credential-management.md) | Credential storage and migration |
| [Secret Scanning](https://github.com/AurelSto/homelab/blob/main/docs/security/secret-scanning.md) | Secret detection and publication review |
| [Git Privacy](https://github.com/AurelSto/homelab/blob/main/docs/security/git-privacy.md) | Git identity and history privacy |
| [Security Validation](https://github.com/AurelSto/homelab/blob/main/docs/security/security-validation.md) | Validation coverage and limitations |

Related repositories:

- [local-ai](https://github.com/AurelSto/local-ai)
- [homelab](https://github.com/AurelSto/homelab)

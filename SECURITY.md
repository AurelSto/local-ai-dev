# Security Policy

## Scope and responsibilities

This repository covers development-specific security for VS Code, Continue, local inference clients, Python tooling, reusable configuration and publication. Prefer local inference, least privilege, protected credentials, reviewed code and reproducible validation. Preserve working infrastructure and document residual risks.

Shared Ollama and RAG deployment belong to [local-ai](https://github.com/AurelSto/local-ai). Host networking, authentication, container security and shared publication controls belong to [homelab](https://github.com/AurelSto/homelab/blob/main/SECURITY.md). This policy supplements those controls; it is not a security certification or penetration test.

## Development environment

Continue uses `http://127.0.0.1:11434`. Prefer loopback-only binding for standalone installations where practical. The shared deployment requires container connectivity, so do not change its listening interface without assessing other clients. Ollama provides no API authentication by default; restrict access through network controls and never expose the unauthenticated API directly to the internet. Local connectivity and firewall inspection alone do not prove external inaccessibility. See [architecture](ARCHITECTURE.md) and the [shared AI architecture](https://github.com/AurelSto/local-ai/blob/main/ARCHITECTURE.md).

The reference configuration disables Ollama cloud functionality, Continue anonymous telemetry, VS Code telemetry and built-in AI features. These settings do not guarantee offline operation: updates, extensions and Git may communicate externally.

Preserve Workspace Trust protections. Review unfamiliar repositories, extensions, tasks and debugging configurations before granting trust. The historical permissive workspace setting requires installation-specific review and is excluded from the reusable template.

Treat generated code and commands as untrusted. Review proposed edits, dependencies, filesystem operations and network activity before execution. Do not supply unnecessary secrets to AI tools or grant them access to credential retrieval commands. Local inference does not isolate malicious code or extensions running under the same account.

## Credentials and repository privacy

Use protected Git credential storage. An unlocked keyring is not a security boundary between same-user processes. Follow [Git Credential Management](https://github.com/AurelSto/homelab/blob/main/docs/security/git-credential-management.md) for configuration, migration, diagnostics and recovery.

Exclude the following from public repositories, examples and issue attachments:

- Tokens, passwords, private keys and private environment configuration.
- Private prompts, conversations, AI session exports and sensitive IDE settings.
- Application databases, private service data, recovery archives and audit records.
- Raw benchmark results, sensitive diagnostic logs, model data and local environments.
- Unnecessary personal information, machine-specific paths and generated artifacts not intended for publication.

Inspect reusable templates for embedded secrets and private paths. Ignore rules neither detect embedded secrets nor remove historical commits. Review author and committer identities using [Git Privacy](https://github.com/AurelSto/homelab/blob/main/docs/security/git-privacy.md).

Classify historical findings under the shared policy. Revoke or rotate exposed credentials where applicable. History rewriting requires separate authorization and recovery preparation; deleting a working-tree file does not erase historical exposure.

## Publication requirements

Apply the shared [Secret Scanning](https://github.com/AurelSto/homelab/blob/main/docs/security/secret-scanning.md) methodology and verify:

1. Intended file inventory, sensitive data exclusions and sanitized examples.
2. Consistency between documented settings and exported configuration templates.
3. Relevant script syntax, configuration validation and installation prerequisites.
4. Accurate benchmark methodology, scoped results and documentation links.
5. Secret scanning of the current candidate and review of relevant reachable history.
6. Exact staged content and intended remote destination before authorized publication.

Previous successful scans do not replace review of modified files. Stop publication on unresolved sensitive findings or material validation failures. Document authorization and remediation boundaries for accepted residual risks. Keep private evidence outside public repositories, including when using public issues in a private project.

## Validation and maintenance

Review IDE privacy, inference endpoints, model profiles, workspace trust, extensions, template integrity, exclusions and relevant scripts. Verify preservation of existing development functionality where changes warrant it. Record prerequisites, scope, expected and observed results, evidence and limitations. Distinguish configuration intent, observed behavior, accepted risks and deferred verification.

Repeat relevant checks before publication and after changes to IDE extensions, inference configuration, trust settings, scripts or dependencies. Reassess shared controls when authentication, network policies or service boundaries change. Revisit accepted risks when assumptions change. Automation complements manual review.

Validation is point-in-time and does not establish complete offline operation, safe arbitrary generated code, same-user isolation, exhaustive secret detection or reproducibility on every platform. Shared external reachability, container isolation, credential persistence and recovery limitations remain governed by [Security Validation](https://github.com/AurelSto/homelab/blob/main/docs/security/security-validation.md). Functional success is not proof of security.

## Reporting security issues

Use private vulnerability reporting if available, otherwise contact the maintainer privately. Include affected component/version, prerequisites, expected and observed behavior, impact, sanitized reproduction details and possible mitigation. Never publish exploitable private infrastructure details or live credentials. Prioritize revocation or rotation of exposed credentials. No guaranteed response time or formal support agreement is provided.

## Related documentation

- [Installation](INSTALLATION.md), [Troubleshooting](TROUBLESHOOTING.md) and [Benchmarks](BENCHMARKS.md).
- [Repository overview](README.md) and [Changelog](CHANGELOG.md).

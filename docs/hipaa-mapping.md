# HIPAA Security Rule — Control Matrix

> Status: Skeleton — completed in Phase 9.

This project implements technical safeguards from the HIPAA Security Rule (45 CFR §164.312) for the mock EHR application.

> **Disclaimer:** This is a portfolio / academic project and is *not* a HIPAA-certified solution. The goal is to demonstrate how Zero Trust architecture maps to HIPAA technical safeguards in a way a real implementation would extend.

## §164.312(a) — Access Control

| Standard | Implementation Specification | ContinuousGuard Control |
|---|---|---|
| §164.312(a)(1) Access control (R) | — | Pomerium IAP enforces identity-based access on every request |
| §164.312(a)(2)(i) Unique user identification (R) | Each user has a unique identifier | Keycloak user IDs (UUIDs) flow through OIDC claims and into every audit log |
| §164.312(a)(2)(ii) Emergency access procedure (R) | Procedures for obtaining ePHI during an emergency | Break-glass admin role with elevated audit + auto-expiring session (planned) |
| §164.312(a)(2)(iii) Automatic logoff (A) | Terminate session after inactivity | Session TTL enforced by Pomerium + revocation via Risk Evaluator |
| §164.312(a)(2)(iv) Encryption and decryption (A) | Encrypt and decrypt ePHI | TLS in transit (edge) + Azure Storage encryption at rest |

(R) = Required, (A) = Addressable

## §164.312(b) — Audit Controls

| Standard | ContinuousGuard Control |
|---|---|
| Hardware, software, and procedural mechanisms that record and examine activity in information systems containing ePHI | Every PEP/PE/PA decision and every EHR access is emitted as a structured JSON audit event to Azure Log Analytics. KQL queries provide the SIEM-style search interface. |

## §164.312(c) — Integrity

| Standard | Implementation Specification | ContinuousGuard Control |
|---|---|---|
| §164.312(c)(1) Integrity (R) | — | TLS protects data in transit; container image hashes pinned and Trivy-scanned |
| §164.312(c)(2) Authentication of ePHI (A) | Mechanisms to authenticate ePHI | (Out of scope for the mock app; documented as a gap.) |

## §164.312(d) — Person or Entity Authentication

| Standard | ContinuousGuard Control |
|---|---|
| Verify that a person or entity seeking access to ePHI is the one claimed | Keycloak with TOTP-based multi-factor authentication; **continuous re-verification** via Risk Evaluator (this is the project's signature contribution) |

## §164.312(e) — Transmission Security

| Standard | Implementation Specification | ContinuousGuard Control |
|---|---|---|
| §164.312(e)(1) Transmission security (R) | — | TLS 1.2+ at all ingress; mTLS between internal Container Apps |
| §164.312(e)(2)(i) Integrity controls (A) | Ensure ePHI is not improperly modified in transit | TLS handles both confidentiality and integrity |
| §164.312(e)(2)(ii) Encryption (A) | Encrypt ePHI in transit | TLS 1.2+; HSTS at the edge |

## Cross-references

- Each control above will, in Phase 9, be cross-referenced to:
  - **NIST SP 800-66 Rev. 2** (HIPAA Security Rule guidance)
  - **NIST CSF 2.0** function/category (PR.AA, DE.CM, etc.)
  - **NIST SP 800-207** ZTA tenet (see [`nist-800-207-mapping.md`](./nist-800-207-mapping.md))

## Honest gaps

(Authored in Phase 9.) Examples we will own up to:

- No Business Associate Agreement workflow
- No formal risk analysis (§164.308 administrative safeguards)
- Mock data only — never real PHI
- TOTP MFA not phishing-resistant (FIDO2 is recommended but cut for time)

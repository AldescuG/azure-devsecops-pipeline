# Azure DevSecOps Pipeline (Shift-Left IaC Security)

Automated **DevSecOps CI/CD pipeline** built with **GitHub Actions**, **Terraform (Azure)**, **Gitleaks**, and **Checkov** to detect misconfigurations and leaked secrets *before* infrastructure reaches production.

> **Scope:** this is a scan-only demo. The Terraform has not been validated with `terraform apply`, and the NSG is not attached to a subnet or NIC.

## Pipeline Architecture

1. **Trigger:** Runs automatically on every `push` or `pull_request` targeting `main`.
2. **Secret Scanning (Gitleaks):** Scans repository history for hardcoded API keys, tokens, and credentials.
3. **IaC Security Scanning (Checkov):** Validates Terraform (`.tf`) files against Azure security best practices and CIS benchmarks (`soft_fail: false` blocks non-compliant code).

---

## Before vs. After (Red vs. Green)

### 1. Vulnerable Deployment Blocked (Failed)
Initial push containing intentional misconfigurations (open RDP, TLS 1.0, public storage access). Checkov failed the pipeline (GitHub lists only the first 10 error annotations per step; the job log has the full list).

![Pipeline Failed](screenshots/01-pipeline-failed.png)

### 2. Remediated & Validated (Passed)
After hardening the Terraform configuration, enabling soft-delete, and documenting accepted lab-scoped exceptions, the pipeline passed cleanly (**0 errors**).

![Pipeline Passed](screenshots/02-pipeline-passed.png)

---

## Security Findings & Remediation Summary

| Check ID | Finding | Security Risk | Remediation Applied |
| :--- | :--- | :--- | :--- |
| `CKV_AZURE_9` | RDP (`3389`) open to `*` | Brute-force & unauthorized remote access | Restricted to management IP (`203.0.113.10/32`) |
| `CKV_AZURE_44` | Outdated TLS (`TLS 1.0`) | Vulnerable to downgrade/MITM attacks | Enforced `min_tls_version = "TLS1_2"` |
| `CKV_AZURE_59` / `CKV_AZURE_190` / `CKV2_AZURE_47` | Public blob/storage access enabled | Data exposure to the internet | Set `allow_nested_items_to_be_public = false` & `public_network_access_enabled = false` |
| `CKV2_AZURE_40` | Shared Key authorization allowed | Over-privileged static access keys | Set `shared_access_key_enabled = false` |
| `CKV2_AZURE_41` | Missing SAS expiration policy | Indefinite token validity if leaked | Added `sas_policy` with 1-hour expiration |
| `CKV_AZURE_33` | Queue logging disabled | Lack of audit trail for storage access | Enabled read/write/delete queue logging |
| `CKV_AZURE_206` | LRS storage replication | Reduced data resilience | Upgraded to `account_replication_type = "GRS"` |
| `CKV2_AZURE_38` | Soft-delete disabled | Permanent data loss on accidental deletion | Added `delete_retention_policy` (7 days) |
| `CKV2_AZURE_1` / `CKV2_AZURE_33` | CMK encryption / Private Endpoint | Enterprise-only dependencies (Key Vault / VNet) | Documented inline `#checkov:skip` with justification |

---

## Repository Structure

```text
azure-devsecops-pipeline/
├── .github/
│   └── workflows/
│       └── security-scan.yml    # GitHub Actions CI/CD workflow
├── screenshots/
│   ├── 01-pipeline-failed.png   # Red state (failed Checkov scan)
│   └── 02-pipeline-passed.png   # Green state (0 errors)
├── terraform/
│   └── main.tf                  # Hardened Azure Terraform IaC
├── .gitignore
└── README.md
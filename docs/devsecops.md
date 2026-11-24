# DevSecOps for the IFQ694 A3 lab

How we manage and secure the lab infrastructure-as-code. The goal: the lab is **defined as code, version-controlled, linted and security-scanned in CI**, and only ever **applied locally** by a team member — never auto-deployed. This mirrors a real DevSecOps workflow and gives us an audit trail for the report.

## The loop

```
author .tf / .yml  ->  commit on a branch (IHFICS-<n>)  ->  open PR
     ->  GitHub Actions: lint + terraform validate + security scan
     ->  review + merge to main
     ->  teammate runs `terraform apply` / `./lab.sh up` on their own PC
     ->  lab stands up on an ISOLATED network; evidence captured
```

Nothing in CI touches a real environment: the pipeline **validates and scans** the code; **`terraform apply` is a human action on the lab PC.**

## The pipeline — `.github/workflows/iac.yml`

| Job | Tool | What it checks |
|---|---|---|
| `lint` | **yamllint** | YAML style across Ansible + compose (`.yamllint.yml`) |
| `lint` | **python json.tool** | every `*.json` parses (sending-profile, etc.) |
| `lint` | **ansible-lint** | playbook/role best practice; installs `community.docker`/`community.general` first so modules resolve (`.ansible-lint`) |
| `tf-format` | **terraform fmt -check -recursive** | canonical formatting across **all** stacks |
| `terraform` | **init -backend=false + validate + tflint** | the **primary Docker stack** is valid and lint-clean (`.tflint.hcl`) |
| `security` | **tfsec** | IaC SAST — misconfigurations in the Terraform (gates the build) |
| `security` | **checkov** | second-opinion policy scan (advisory to start) |

It runs on pushes/PRs that touch `environment/iac/**`, and on demand (`workflow_dispatch`), pinned to **Terraform 1.5.5** to match the team's local version.

> **Why only the Docker stack is fully validated.** `terraform validate`/`tflint` need the provider plugins installed by `init`. The Docker stack uses reliable providers (`kreuzwerker/docker`, `hashicorp/local`) and is the one the team actually `apply`s on the Win10+WSL2+Docker PC, so CI validates it end to end. The alternative full-VM stacks (`terraform-libvirt`, `vmware/terraform-vmrest`) depend on a hypervisor-specific community provider and a live host (KVM, or the VMware `vmrest` daemon); CI **format-checks** them, and you validate them locally where that provider/host exists. `terraform plan`/`apply` always run locally, never in CI.

## Secrets handling

- **No real secrets in the repo.** The only credential-like values are **lab placeholders** (e.g. GoPhish's initial admin password), which are changed on first login.
- Terraform secrets come from **`terraform.tfvars`** (gitignored) or `TF_VAR_*` env vars. Each stack ships a **`terraform.tfvars.example`** template; copy it, fill it locally, keep the real file out of git.
- `.gitignore` blocks **`*.tfstate`** (state can contain secrets), `**/.terraform/`, `*.tfvars` (except `*.tfvars.example`), `*.key`/`*.pem`, and `.env`.
- The VMware REST API credentials (`vmrest -C`) live only in the local, gitignored `terraform.tfvars`.
- For CI that ever needs a value, use **GitHub Encrypted Secrets** (`${{ secrets.* }}`) — never a committed file. The current pipeline needs none.

## How this maps to the assessment

- **Task 1 (Environment setup, 10%)** — the lab is reproducible and documented *as code*; the CI run and the committed config are strong evidence for the "complete, repeatable documentation" HD criterion. Screenshot a green pipeline run for the appendix.
- **Human factors / reflection (Task 5)** — DevSecOps is itself a human-factors control: peer review on PRs, least-privilege secrets, and "shift-left" security scanning reduce the chance of a risky misconfiguration reaching the lab. Worth a paragraph linking process controls to human error.
- **Live demo (Task 6)** — showing the pipeline and a one-command `apply` is a credible, professional way to tour the environment.

## Working conventions

Branches/commits/PRs carry the Jira key (`IHFICS-<n>`) per [CONTRIBUTING.md](../CONTRIBUTING.md), so IaC changes show up on the Jira story. Keep each stack's change on its own PR where possible so the security scan result is easy to attribute.

> Ethics unchanged: the pipeline secures the *config*; the lab it builds is isolated (no internet/QUT route), with fictional targets and the fictional domain only.

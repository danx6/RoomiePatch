# RoomiePatch infrastructure (Terraform)

Terraform describes the existing Azure resources for the RoomiePatch server, so changes
are written in files, reviewed with `terraform plan`, and only then applied.
The application itself is deployed separately with Docker over SSH.

## What is managed

| File | Resources |
|---|---|
| `network.tf` | resource group, virtual network + subnet, firewall rules (NSG), static public IP, network card |
| `compute.tf` | Ubuntu 24.04 VM (its OS disk is managed as part of the VM) |
| `imports.tf` | links the resources above to the ones that already exist in Azure |

All of them existed before Terraform (created in the Azure portal). They were **imported**:
Terraform recorded them in its state file without changing anything in Azure.
Important resources have `prevent_destroy = true`, so Terraform refuses to delete them.

## First-time setup (Windows)

```
az login --tenant <your tenant id>
cd infra
copy terraform.tfvars.example terraform.tfvars   # then put your subscription ID in it
terraform init
```

## Everyday commands

| Command | What it does | Changes Azure? |
|---|---|---|
| `terraform fmt` | tidy the formatting of the .tf files | no |
| `terraform validate` | check the files for mistakes | no |
| `terraform plan` | show what would change | no (read only) |
| `terraform apply` | make the changes shown by plan (asks "yes" first) | **yes** |
| `terraform output` | print the public IP and SSH command | no |
| `terraform state list` | list what Terraform manages | no |

Before every `apply`, read the plan. Stop if it says **must be replaced** or **destroy**.
Never run `terraform destroy` on this project.

## Files that stay on your PC (git-ignored)

- `terraform.tfstate`: Terraform's record of the real Azure resources (IDs, settings).
  Do not delete or edit it by hand; keep a backup copy.
- `terraform.tfvars`: your subscription ID.
- `.terraform/`: the downloaded Azure provider.

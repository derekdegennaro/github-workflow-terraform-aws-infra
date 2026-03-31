# Plan: Terraform State Backend Bootstrap

## Context
New AWS account with a greenfield GitHub repo. The goal is a one-time manually-run Terraform module that creates the S3 + DynamoDB state backend infrastructure, plus GitHub Actions OIDC authentication, before any other automation exists. The bootstrap module cannot itself use the remote backend it creates (chicken-and-egg), so it uses local state.

## Directory structure to create

```
bootstrap/
├── versions.tf      # terraform + provider version constraints
├── variables.tf     # region, project_name, github_org, github_repo, tags
├── main.tf          # all resources
└── outputs.tf       # bucket name, table name, role ARN (for use in other modules)
.gitignore           # repo root
```

## Resources in bootstrap/main.tf

### Provider
- `aws` provider, region from variable

### Data sources
- `data.aws_caller_identity.current` — used to embed account ID in globally-unique bucket name

### S3 bucket (state storage)
- `aws_s3_bucket` — name: `${var.project_name}-tfstate-${account_id}`
- `aws_s3_bucket_versioning` — enabled (allows state recovery)
- `aws_s3_bucket_server_side_encryption_configuration` — AES256 (SSE-S3)
- `aws_s3_bucket_public_access_block` — block all public access
- `aws_s3_bucket_lifecycle_configuration` — noncurrent version expiration after 90 days (keeps costs low)

### DynamoDB table (state locking)
- `aws_dynamodb_table` — partition key `LockID` (String), billing mode `PAY_PER_REQUEST`

### GitHub OIDC (one-time per account)
- `aws_iam_openid_connect_provider` — for `token.actions.githubusercontent.com`
- `aws_iam_role` — assumable by GitHub Actions via OIDC, scoped to the specific repo/branch using condition keys (`repo:${github_org}/${github_repo}:*`)
- `aws_iam_role_policy` — inline policy granting the role permissions to read/write state in the S3 bucket and lock/unlock in DynamoDB (least-privilege, no broad AdministratorAccess)

> The IAM role for day-to-day Terraform runs (with permissions to manage actual infra) will be created later as part of the main infrastructure code. This bootstrap role is scoped only to state backend access.

## Variables (bootstrap/variables.tf)

| Variable | Default | Purpose |
|---|---|---|
| `aws_region` | `us-east-1` | Region for all resources |
| `project_name` | `github-workflow-tf` | Prefix for resource names |
| `github_org` | (required) | GitHub org or username |
| `github_repo` | (required) | Repository name |
| `tags` | `{}` | Additional tags merged with defaults |

## Outputs (bootstrap/outputs.tf)
- `state_bucket_name` — needed for `backend "s3"` blocks in future modules
- `state_bucket_arn` — needed for IAM policies
- `dynamodb_table_name` — needed for `backend "s3"` lock table
- `github_actions_role_arn` — needed for GitHub Actions workflow `role-to-assume`

## .gitignore (repo root)
Exclude: `.terraform/`, `*.tfstate`, `*.tfstate.backup`, `*.tfvars` (user creates their own)
Keep: `.terraform.lock.hcl` (lock file should be committed)

## Important notes in code comments
- Bootstrap uses **local state** — the generated `terraform.tfstate` file must be kept safe (backed up or migrated to S3 after the bucket exists)
- Instructions for migrating local state to S3: add `backend "s3"` block, run `terraform init -migrate-state`
- OIDC thumbprint is static for GitHub's OIDC endpoint

## Verification
1. `cd bootstrap && terraform init` — should succeed with local backend
2. `terraform plan -var github_org=<org> -var github_repo=<repo>` — review plan (~8 resources)
3. `terraform apply` — creates S3 bucket, DynamoDB table, OIDC provider, IAM role
4. Confirm in AWS console: S3 bucket exists with versioning + encryption + public access blocked; DynamoDB table exists; IAM OIDC provider and role exist
5. Outputs printed — copy for use in future `backend "s3"` config and GitHub Actions workflow

output "state_bucket_name" {
  description = "Name of the S3 bucket used for Terraform state. Use as `bucket` in backend \"s3\" blocks."
  value       = aws_s3_bucket.tfstate.id
}

output "state_bucket_arn" {
  description = "ARN of the S3 state bucket. Use when writing IAM policies for additional roles."
  value       = aws_s3_bucket.tfstate.arn
}

output "dynamodb_table_name" {
  description = "Name of the DynamoDB table used for state locking. Use as `dynamodb_table` in backend \"s3\" blocks."
  value       = aws_dynamodb_table.tfstate_lock.id
}

output "github_actions_role_arn" {
  description = "ARN of the IAM role GitHub Actions assumes via OIDC. Use as `role-to-assume` in your workflow's aws-actions/configure-aws-credentials step."
  value       = aws_iam_role.github_actions_terraform.arn
}

output "backend_config_snippet" {
  description = "Copy-paste snippet for backend \"s3\" blocks in other Terraform modules."
  value       = <<-EOT
    backend "s3" {
      bucket         = "${aws_s3_bucket.tfstate.id}"
      key            = "<module-name>/terraform.tfstate"
      region         = "${var.aws_region}"
      dynamodb_table = "${aws_dynamodb_table.tfstate_lock.id}"
      encrypt        = true
    }
  EOT
}

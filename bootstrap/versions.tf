terraform {
  required_version = ">= 1.5.0"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
  }

  # This bootstrap module intentionally uses local state.
  # After running `terraform apply`, migrate to S3 by adding:
  #

  backend "s3" {
    bucket         = "github-workflow-tf-tfstate-703210033355"
    key            = "bootstrap/terraform.tfstate"
    region         = "us-east-1"
    dynamodb_table = "github-workflow-tf-tfstate-lock"
    encrypt        = true
  }

  #
  # Then run: terraform init -migrate-state
}

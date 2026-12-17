#Define Terraform Providers and Backend
terraform {
  required_version = ">= 1.10"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 6.0"
    }
  }

  backend "s3" {
    bucket       = "tfstate-tftutorial-ACCOUNTID-ca-central-1-an" # vars not allowed here
    key          = "tftutorial-key"                               # vars not allowed here
    region       = "ca-central-1"                                 # vars not allowed here
    encrypt      = true
    use_lockfile = true # S3 native locking, no DynamoDB needed
  }

}

# Default provider: AWS
provider "aws" {
  region = "ca-central-1"
  default_tags {
    tags = {
      Environment = var.environment_name
      Terraform   = "True"
    }
  }
}

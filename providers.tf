provider "aws" {
  region = "eu-west-3"

  default_tags {
    tags = {
      Project   = "aws-terraform-secure-infra"
      ManagedBy = "Terraform"
      Owner     = "Vladimir-Meltsov"
    }
  }
}
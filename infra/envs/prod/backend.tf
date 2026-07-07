terraform {
  backend "s3" {
    bucket         = "devops-assessment-terraform-state"
    key            = "prod/terraform.tfstate"
    region         = "us-east-1"
    dynamodb_table = "devops-assessment-terraform-locks"
    encrypt        = true
  }
}

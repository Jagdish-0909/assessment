terraform {
  required_version = ">= 1.5.0"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
  }
}

provider "aws" {
  region = var.aws_region

  default_tags {
    tags = {
      Project     = var.project_name
      Environment = var.environment
      ManagedBy   = "terraform"
    }
  }
}

module "network" {
  source = "../../modules/network"

  project_name   = var.project_name
  environment    = var.environment
  vpc_cidr       = var.vpc_cidr
  container_port = var.container_port
}

module "rds" {
  source = "../../modules/rds"

  project_name            = var.project_name
  environment             = var.environment
  db_subnet_group_name    = module.network.db_subnet_group_name
  rds_security_group_id   = module.network.rds_security_group_id
  db_name                 = var.db_name
  db_username             = var.db_username
  db_password             = var.db_password
  instance_class          = var.rds_instance_class
  allocated_storage       = var.rds_allocated_storage
  max_allocated_storage   = var.rds_max_allocated_storage
  backup_retention_period = var.rds_backup_retention_period
  deletion_protection     = var.rds_deletion_protection
  multi_az                = var.rds_multi_az
  skip_final_snapshot     = var.rds_skip_final_snapshot
}

module "ecs" {
  source = "../../modules/ecs"

  project_name          = var.project_name
  environment           = var.environment
  aws_region            = var.aws_region
  private_subnet_ids    = module.network.private_subnet_ids
  ecs_security_group_id = module.network.ecs_security_group_id
  target_group_arn      = module.network.target_group_arn
  db_host               = module.rds.address
  db_port               = module.rds.port
  db_name               = var.db_name
  db_username           = var.db_username
  db_password_ssm_arn   = module.rds.db_password_ssm_arn
  ecs_cpu               = var.ecs_cpu
  ecs_memory            = var.ecs_memory
  ecs_desired_count     = var.ecs_desired_count
  container_image       = var.container_image
  container_port        = var.container_port
  log_retention_days    = var.log_retention_days

  depends_on = [module.network, module.rds]
}

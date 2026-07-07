variable "aws_region" {
  description = "AWS region"
  type        = string
  default     = "us-east-1"
}

variable "project_name" {
  description = "Project name"
  type        = string
  default     = "devops-assessment"
}

variable "environment" {
  description = "Environment name"
  type        = string
  default     = "prod"
}

variable "vpc_cidr" {
  description = "VPC CIDR block"
  type        = string
  default     = "10.1.0.0/16"
}

variable "db_name" {
  description = "Database name"
  type        = string
  default     = "appdb"
}

variable "db_username" {
  description = "Database username"
  type        = string
  sensitive   = true
}

variable "db_password" {
  description = "Database password"
  type        = string
  sensitive   = true
}

variable "container_image" {
  description = "Application container image"
  type        = string
  default     = "nginx:alpine"
}

variable "container_port" {
  description = "Application container port"
  type        = number
  default     = 80
}

variable "ecs_cpu" {
  description = "ECS task CPU units"
  type        = number
}

variable "ecs_memory" {
  description = "ECS task memory (MiB)"
  type        = number
}

variable "ecs_desired_count" {
  description = "Desired ECS task count"
  type        = number
}

variable "log_retention_days" {
  description = "CloudWatch log retention"
  type        = number
}

variable "rds_instance_class" {
  description = "RDS instance class"
  type        = string
}

variable "rds_allocated_storage" {
  description = "RDS allocated storage (GB)"
  type        = number
}

variable "rds_max_allocated_storage" {
  description = "RDS max autoscaling storage (GB)"
  type        = number
}

variable "rds_backup_retention_period" {
  description = "RDS backup retention (days)"
  type        = number
}

variable "rds_deletion_protection" {
  description = "Enable RDS deletion protection"
  type        = bool
}

variable "rds_multi_az" {
  description = "Enable RDS Multi-AZ"
  type        = bool
}

variable "rds_skip_final_snapshot" {
  description = "Skip final snapshot on destroy"
  type        = bool
}

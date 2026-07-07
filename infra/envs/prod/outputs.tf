output "environment" {
  description = "Deployed environment"
  value       = var.environment
}

output "vpc_id" {
  description = "VPC ID"
  value       = module.network.vpc_id
}

output "alb_dns_name" {
  description = "ALB DNS name"
  value       = module.network.alb_dns_name
}

output "ecs_cluster_name" {
  description = "ECS cluster name"
  value       = module.ecs.cluster_name
}

output "ecs_service_name" {
  description = "ECS service name"
  value       = module.ecs.service_name
}

output "rds_endpoint" {
  description = "RDS endpoint (private)"
  value       = module.rds.endpoint
}

output "security_group_ids" {
  description = "Security group IDs"
  value = {
    alb = module.network.alb_security_group_id
    ecs = module.network.ecs_security_group_id
    rds = module.network.rds_security_group_id
  }
}

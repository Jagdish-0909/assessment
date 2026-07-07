aws_region   = "us-east-1"
project_name = "devops-assessment"
environment  = "prod"
vpc_cidr     = "10.1.0.0/16"

db_name     = "appdb"
db_username = "appuser"
db_password = "changeme_prod_use_secrets_manager"

container_image    = "nginx:alpine"
container_port     = 80
ecs_cpu            = 512
ecs_memory         = 1024
ecs_desired_count  = 2
log_retention_days = 30

# Prod: larger instances, longer backups, deletion protection enabled
rds_instance_class          = "db.t3.small"
rds_allocated_storage       = 50
rds_max_allocated_storage   = 200
rds_backup_retention_period = 30
rds_deletion_protection     = true
rds_multi_az                = true
rds_skip_final_snapshot     = false

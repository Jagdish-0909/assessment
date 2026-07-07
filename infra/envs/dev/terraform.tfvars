aws_region   = "us-east-1"
project_name = "devops-assessment"
environment  = "dev"
vpc_cidr     = "10.0.0.0/16"

db_name     = "appdb"
db_username = "appuser"
db_password = "changeme_dev_only"

container_image   = "nginx:alpine"
container_port    = 80
ecs_cpu           = 256
ecs_memory        = 512
ecs_desired_count = 1
log_retention_days = 7

# Dev: smaller instances, shorter backups, no deletion protection
rds_instance_class          = "db.t3.micro"
rds_allocated_storage       = 20
rds_max_allocated_storage   = 50
rds_backup_retention_period = 3
rds_deletion_protection     = false
rds_multi_az                = false
rds_skip_final_snapshot     = true

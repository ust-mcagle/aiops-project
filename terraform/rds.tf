data "aws_rds_engine_version" "mariadb" {
  engine       = "mariadb"
  default_only = true
}

resource "aws_db_parameter_group" "mariadb" {
  name   = "cheatsheet-mariadb"
  family = data.aws_rds_engine_version.mariadb.parameter_group_family

  parameter {
    name  = "local_infile"
    value = "1"
  }

  parameter {
    name  = "require_secure_transport"
    value = "0"
  }
}

resource "aws_db_instance" "primary" {
  identifier              = "cheatsheet-primary"
  engine                  = "mariadb"
  engine_version          = data.aws_rds_engine_version.mariadb.version
  instance_class          = "db.t3.micro"
  allocated_storage       = 20
  db_name                 = "shop"
  username                = "app"
  password                = var.db_password
  parameter_group_name    = aws_db_parameter_group.mariadb.name
  vpc_security_group_ids  = [aws_security_group.db.id]
  publicly_accessible     = false
  backup_retention_period = 1
  skip_final_snapshot     = true
  apply_immediately       = true
}

resource "aws_db_instance" "replica" {
  identifier             = "cheatsheet-replica"
  replicate_source_db    = aws_db_instance.primary.identifier
  instance_class         = "db.t3.micro"
  parameter_group_name   = aws_db_parameter_group.mariadb.name
  vpc_security_group_ids = [aws_security_group.db.id]
  publicly_accessible    = false
  skip_final_snapshot    = true
  apply_immediately      = true
}

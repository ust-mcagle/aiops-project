output "site_url" {
  value = "http://${aws_instance.web.public_ip}"
}

output "instance_id" {
  value = aws_instance.web.id
}

output "db_primary_id" {
  value = aws_db_instance.primary.identifier
}

output "db_primary_endpoint" {
  value = aws_db_instance.primary.address
}

output "db_replica_endpoint" {
  value = aws_db_instance.replica.address
}

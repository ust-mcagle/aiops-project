output "site_url" {
  value = "http://${aws_instance.lamp.public_ip}"
}

output "instance_id" {
  value = aws_instance.lamp.id
}

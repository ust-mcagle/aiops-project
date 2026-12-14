variable "region" {
  type    = string
  default = "us-east-1"
}

variable "instance_type" {
  type    = string
  default = "t3.micro"
}

variable "db_password" {
  type      = string
  sensitive = true
}

variable "repo_raw_base" {
  type    = string
  default = "https://raw.githubusercontent.com/ust-mcagle/aiops-project/main"
}

variable "alert_email" {
  type        = string
  description = "Email address that receives CloudWatch alarm notifications"
}

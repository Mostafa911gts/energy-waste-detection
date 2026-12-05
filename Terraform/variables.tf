variable "vpc_id" {
  description = "AWS VPC ID"
  type        = string
}

variable "subnet_ids" {
  description = "AWS subnet IDs"
  type        = list(string)
}

variable "allowed_cidr" {
  description = "IP range allowed to access the API"
  type        = string
}

variable "gmail_address" {
  description = "Gmail address used for alerts"
  type        = string
}

variable "lab_role_arn" {
  description = "AWS IAM role ARN"
  type        = string
}
variable "alert_recipients" {
  description = "Email recipients for anomaly alerts"
  type        = string
}
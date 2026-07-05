variable "project_name" {
  description = "Name of the project"
  type        = string
  default     = "aws-terraform-secure-infra"
}

variable "vpc_cidr" {
  description = "CIDR block for the VPC"
  type        = string
  default     = "10.0.0.0/16"
}

variable "public_subnet_cidr" {
  description = "CIDR block for the public subnet"
  type        = string
  default     = "10.0.1.0/24"
}

variable "admin_cidr" {
  description = "Public IPv4 CIDR allowed to access SSH"
  type        = string

  validation {
    condition     = can(cidrnetmask(var.admin_cidr)) && endswith(var.admin_cidr, "/32")
    error_message = "admin_cidr must be a valid IPv4 /32 CIDR, for example 203.0.113.10/32."
  }
}
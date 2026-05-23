variable "aws_region" {
  default = "us-east-1"
}

variable "key_name" {
  description = "Existing AWS key pair name"
  type        = string
}

variable "my_ip" {
  description = "Your public IP with /32"
  type        = string
}

variable "instance_type" {
  default = "t2.micro"
}

variable "ami_id" {
  description = "Pinned Amazon Linux 2023 AMI ID"
  type        = string
}

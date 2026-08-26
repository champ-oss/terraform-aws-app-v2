terraform {
  required_version = ">= 1.5.0"
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = ">= 5.96.0"
    }
    random = {
      source  = "hashicorp/random"
      version = ">= 3.6.0"
    }
  }
}

variable "availability_zones" {
  description = "AZs to place the example subnets in. Two minimum: a DB subnet group spans at least two AZs"
  type        = list(string)
  default     = ["us-east-2a", "us-east-2b"]
}

variable "vpc_cidr" {
  description = "CIDR for the example VPC. The module defaults to no CIDR based ingress or egress, so this only has to be large enough to carve the subnets out of"
  type        = string
  default     = "10.0.0.0/16"
}

resource "random_id" "this" {
  byte_length = 3
}

resource "aws_vpc" "this" {
  cidr_block           = var.vpc_cidr
  enable_dns_support   = true
  enable_dns_hostnames = true

  tags = {
    Name = "terraform-aws-app-${random_id.this.hex}"
  }
}

resource "aws_subnet" "private" {
  count             = length(var.availability_zones)
  vpc_id            = aws_vpc.this.id
  availability_zone = var.availability_zones[count.index]
  cidr_block        = cidrsubnet(var.vpc_cidr, 8, count.index)

  tags = {
    Name = "terraform-aws-app-${random_id.this.hex}-private-${count.index}"
    Type = "Private"
  }
}


resource "aws_security_group" "client" {
  name_prefix = "test-app-sg-client-"
  description = "example client security group"
  vpc_id      = aws_vpc.this.id

  lifecycle {
    create_before_destroy = true
  }
}

module "this" {
  source             = "../../"
  private_subnet_ids = aws_subnet.private[*].id
  vpc_id             = aws_vpc.this.id
}

locals {
  # The deny rules use rule numbers 1-99, so they are evaluated before the
  # allow-all rules (100 and 101), which keep the upstream module defaults.
  default_network_acl_deny_rules = [
    for index, cidr in var.default_network_acl_deny_cidrs : {
      rule_no    = index + 1
      action     = "deny"
      from_port  = 0
      to_port    = 0
      protocol   = "-1"
      cidr_block = cidr
    }
  ]

  default_network_acl_allow_rules = [
    {
      rule_no    = 100
      action     = "allow"
      from_port  = 0
      to_port    = 0
      protocol   = "-1"
      cidr_block = "0.0.0.0/0"
    },
    {
      rule_no         = 101
      action          = "allow"
      from_port       = 0
      to_port         = 0
      protocol        = "-1"
      ipv6_cidr_block = "::/0"
    },
  ]
}

terraform {
  required_version = "~> 1.0"

  # see https://www.terraform.io/language/modules/develop/providers#passing-providers-explicitly for more information
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = ">= 5.0"
    }
  }
}

module "vpc" {
  #checkov:skip=CKV_AWS_338:Flow-log retention is set by the caller through flow_log_cloudwatch_log_group_retention_in_days (network-infrastructure uses 30 days, DEVOP-749)
  source  = "terraform-aws-modules/vpc/aws"
  version = "6.7.3" #checkov:skip=CKV_TF_1:Registry module pinned to an exact release; a commit-hash git source would stop checkov from scanning the module

  # General
  name            = var.name
  azs             = var.azs
  cidr            = var.cidr
  private_subnets = var.private_subnets
  public_subnets  = var.public_subnets

  # Gateways
  enable_nat_gateway = true
  enable_vpn_gateway = false

  # Flow Logs
  create_flow_log_cloudwatch_iam_role             = var.enable_flow_log
  create_flow_log_cloudwatch_log_group            = var.enable_flow_log
  enable_flow_log                                 = var.enable_flow_log
  flow_log_cloudwatch_log_group_retention_in_days = var.flow_log_cloudwatch_log_group_retention_in_days

  # DNS
  enable_dns_support   = true
  enable_dns_hostnames = var.enable_dns_hostnames

  # Default network ACL
  default_network_acl_ingress = concat(local.default_network_acl_deny_rules, local.default_network_acl_allow_rules)
  default_network_acl_egress  = concat(local.default_network_acl_deny_rules, local.default_network_acl_allow_rules)

  # Tags
  tags = {
    Terraform   = "true"
    Environment = var.name
  }
}

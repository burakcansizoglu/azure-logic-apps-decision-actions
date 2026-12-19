terraform {
  required_version = ">= 1.6.0"

  required_providers {
    azapi = {
      source  = "Azure/azapi"
      version = "2.14.0"
    }
  }
}

provider "azapi" {
  skip_provider_registration = true
  subscription_id            = split("/", var.resource_group_id)[2]
}

variable "resource_group_id" {
  description = "ARM ID of a dedicated, existing Azure lab resource group."
  type        = string

  validation {
    condition     = can(regex("(?i)^/subscriptions/[0-9a-f]{8}(-[0-9a-f]{4}){3}-[0-9a-f]{12}/resourceGroups/[^/]+$", var.resource_group_id))
    error_message = "Use an ARM resource group ID with a subscription ID and group name."
  }
}

variable "location" {
  description = "Azure region eligible for the Automation preview."
  type        = string
  default     = "swedencentral"
}

variable "automation_name" {
  description = "Choose a unique name for the lab Automation environment."
  type        = string

  validation {
    condition     = can(regex("^[a-z0-9][a-z0-9_-]{0,30}[a-z0-9]$", var.automation_name))
    error_message = "Use 2 to 32 lowercase letters, digits, hyphens or underscores. Start and end with a letter or digit."
  }
}

resource "azapi_resource" "automation_environment" {
  type      = "Microsoft.Logic/automationProjects@2026-04-01-preview"
  name      = var.automation_name
  parent_id = var.resource_group_id
  location  = var.location

  body = {
    properties = {
      description = "Synthetic ticket-routing lab"
    }
  }

  tags = {
    purpose = "synthetic-ticket-lab"
  }
}

variable "subscription_id" {
  description = "Azure subscription ID to deploy into"
  type        = string
}

variable "project" {
  description = "Short project name used in resource names"
  type        = string
  default     = "portfolio"
}

variable "environment" {
  description = "Environment name (e.g. dev, prod)"
  type        = string
  default     = "prod"
}

variable "location" {
  description = "Azure region"
  type        = string
  default     = "eastus"
}

variable "kubernetes_version" {
  description = "AKS Kubernetes version. Leave null to use the current default."
  type        = string
  default     = null
}

variable "node_count" {
  description = "Number of nodes in the default node pool"
  type        = number
  default     = 1
}

variable "node_vm_size" {
  description = "VM size for AKS nodes. Small burstable size keeps cost down."
  type        = string
  default     = "Standard_B2s_v2"
}

variable "tags" {
  description = "Tags applied to every resource"
  type        = map(string)
  default = {
    project    = "portfolio"
    managed_by = "terraform"
  }
}

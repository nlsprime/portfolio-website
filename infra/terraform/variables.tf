variable "subscription_id" {
  description = "Azure subscription to deploy into"
  type        = string
}

variable "location" {
  description = "Azure region"
  type        = string
  default     = "eastus"
}

variable "image" {
  description = "Container image used when the app is first created"
  type        = string
  default     = "ghcr.io/nlsprime/portfolio-website:initial"
}

variable "target_port" {
  description = "Port the app listens on inside the container"
  type        = number
  default     = 3000
}

variable "health_path" {
  description = "HTTP path used for health probes"
  type        = string
  default     = "/healthz"
}

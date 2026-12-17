# Variable definitions. Do not put values in here, they go in *.auto.tfvars files.
# Variables with a default only need a value in environment.auto.tfvars if you
# want something different.

variable "environment_name" {
  description = "A short name for this environment, used in resource names"
  type        = string

  validation {
    condition     = can(regex("^[a-z][a-z0-9-]{1,19}$", var.environment_name))
    error_message = "environment_name must be 2-20 lowercase letters, digits and hyphens, starting with a letter."
  }
}

variable "ssh_public_key_path" {
  description = "Path to the public half of the SSH key created in step 0"
  type        = string
  default     = "~/.ssh/tftutorial.pub"
}

variable "campus_cidr" {
  description = "USask campus network. The only addresses allowed to SSH to the web instance."
  type        = string
  default     = "128.233.0.0/16"
}

variable "domain_name" {
  description = "Your site's name under servicehosting.ca, for example myproject-tftutorial.servicehosting.ca"
  type        = string

  validation {
    condition     = can(regex("^[a-z0-9]([a-z0-9-]*[a-z0-9])?(\\.[a-z0-9]([a-z0-9-]*[a-z0-9])?)*\\.servicehosting\\.ca$", var.domain_name))
    error_message = "domain_name must be a lowercase name ending in .servicehosting.ca, for example myproject-tftutorial.servicehosting.ca."
  }
}

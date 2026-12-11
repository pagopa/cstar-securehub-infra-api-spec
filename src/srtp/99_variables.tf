# general

variable "prefix" {
  type = string
  validation {
    condition = (
      length(var.prefix) <= 6
    )
    error_message = "Max length is 6 chars."
  }
}

variable "env" {
  type = string
}

variable "env_short" {
  type = string
  validation {
    condition = (
      length(var.env_short) == 1
    )
    error_message = "Length must be 1 chars."
  }
}

variable "domain" {
  type = string
  validation {
    condition = (
      length(var.domain) <= 12
    )
    error_message = "Max length is 12 chars."
  }
}

variable "location_short" {
  type = string
  validation {
    condition = (
      length(var.location_short) == 3
    )
    error_message = "Length must be 3 chars."
  }
  description = "One of wue, neu"
}

variable "enable_auth_send" {
  type        = bool
  description = "Enable auth on RTP send API"
  default     = true
}

variable "activation_rate_limit_calls" {
  type        = number
  description = "Maximum number of repeated non-transient error responses allowed per client IP, operation and status code within the renewal period"
  default     = 10
}

variable "activation_rate_limit_renewal_period" {
  type        = number
  description = "Rate-limit renewal window in seconds for activation, deactivation and takeover operations"
  default     = 60
}

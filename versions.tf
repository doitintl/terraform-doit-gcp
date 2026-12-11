terraform {
  required_version = ">= 1.3"

  required_providers {
    google = {
      source  = "hashicorp/google"
      version = ">= 6.0"
    }
    doit = {
      source  = "doitintl/doit"
      version = ">= 1.14.0"
    }
  }
}

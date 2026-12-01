terraform {
  required_version = ">= 1.6"

  required_providers {
    railway = {
      source  = "terraform-community-providers/railway"
      version = "~> 0.6.3"
    }
    random = {
      source  = "hashicorp/random"
      version = "~> 3.6"
    }
  }
}

# El token se lee de la variable railway_token (archivo secret.auto.tfvars, ignorado por git).
provider "railway" {
  token = var.railway_token
}

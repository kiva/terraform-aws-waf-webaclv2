terraform {
  required_version = ">= 1.0.2"

  required_providers {
    aws = {
      source = "hashicorp/aws"
      # 5.90.1 is the first release with ja3_fingerprint / ja4_fingerprint rate-limit keys.
      version = ">= 5.90.1"
    }
  }
}

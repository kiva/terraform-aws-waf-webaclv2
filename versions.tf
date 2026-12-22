terraform {
  required_version = ">= 1.2.0"

  required_providers {
    aws = {
      source = "hashicorp/aws"
      # 6.5.0 is the first release with the asn rate-limit key (ja3_fingerprint and
      # ja4_fingerprint arrived in 5.90.1).
      version = ">= 6.5.0"
    }
  }
}

provider "aws" {
  region = "us-west-2"
}

#####
# Rate limiting on composite keys that include the client's TLS fingerprint
#####
module "waf" {
  source = "../.."

  name_prefix = "test-waf-rate-limit-custom-keys"

  allow_default_action = true

  create_alb_association = false

  visibility_config = {
    cloudwatch_metrics_enabled = false
    metric_name                = "test-waf-rate-limit-custom-keys"
    sampled_requests_enabled   = false
  }

  rules = [
    {
      # One counter per (JA4 fingerprint, source IP) pair. The fingerprint on its own is
      # shared by every user of a given browser build, so pairing it with the IP keeps one
      # heavy client from spending the budget of everyone else on the same build.
      name     = "rate-limit-ja4-and-ip"
      priority = "1"
      action   = "block"

      visibility_config = {
        cloudwatch_metrics_enabled = false
        metric_name                = "rate-limit-ja4-and-ip"
        sampled_requests_enabled   = false
      }

      rate_based_statement = {
        limit                 = 300
        evaluation_window_sec = 300
        aggregate_key_type    = "CUSTOM_KEYS"

        custom_keys = [
          {
            ja4_fingerprint = {
              # Requests WAF cannot fingerprint are left out of this rule's counting.
              fallback_behavior = "NO_MATCH"
            }
          },
          {
            ip = {}
          },
        ]
      }
    },
    {
      # One counter per (JA4 fingerprint, User-Agent) pair, regardless of source IP. This
      # follows a client across a rotating proxy pool; set the limit above what the most
      # common real browser build sends in the window, or add a scope_down_statement.
      #
      # AWS WAF leaves a request out of a rate-based rule when it lacks any part of the
      # key, so a client that sends no User-Agent header is never counted here. Pair this
      # rule with one that does not depend on the header, such as the JA4 and ASN rule
      # below, or block requests without a User-Agent in an earlier rule.
      name     = "rate-limit-ja4-and-user-agent"
      priority = "2"
      action   = "count"

      visibility_config = {
        cloudwatch_metrics_enabled = false
        metric_name                = "rate-limit-ja4-and-user-agent"
        sampled_requests_enabled   = false
      }

      rate_based_statement = {
        limit                 = 2000
        evaluation_window_sec = 300
        aggregate_key_type    = "CUSTOM_KEYS"

        custom_keys = [
          {
            ja4_fingerprint = {
              fallback_behavior = "NO_MATCH"
            }
          },
          {
            header = {
              name     = "user-agent"
              priority = 0
              type     = "NONE"
            }
          },
        ]
      }
    },
    {
      # One counter per (JA4 fingerprint, network) pair. A tool run from a hosting provider
      # shares one counter however many of that provider's addresses it uses, and a breach
      # only affects that fingerprint on that network.
      name     = "rate-limit-ja4-and-asn"
      priority = "3"
      action   = "count"

      visibility_config = {
        cloudwatch_metrics_enabled = false
        metric_name                = "rate-limit-ja4-and-asn"
        sampled_requests_enabled   = false
      }

      rate_based_statement = {
        limit                 = 1000
        evaluation_window_sec = 300
        aggregate_key_type    = "CUSTOM_KEYS"

        custom_keys = [
          {
            ja4_fingerprint = {
              fallback_behavior = "NO_MATCH"
            }
          },
          {
            asn = {}
          },
        ]
      }
    },
  ]

  tags = {
    "Environment" = "test"
  }
}

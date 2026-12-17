locals {
  product             = "${var.prefix}-${var.env_short}"
  project             = "${var.prefix}-${var.env_short}-${var.location_short}-${var.domain}"
  project_no_location = "${var.prefix}-${var.env_short}-${var.domain}"

  # APIM
  apim_rg_name      = "cstar-${var.env_short}-api-rg"
  apim_name         = "cstar-${var.env_short}-apim"
  apim_logger_id    = "${data.azurerm_api_management.apim.id}/loggers/${local.project}-apim-logger"
  api_management_id = data.azurerm_api_management.apim.id

  dns_external_domain    = "pagopa.it"
  dns_zone               = "${var.env != "prod" ? "${var.env}." : ""}${var.prefix}.${local.dns_external_domain}"
  rtp_fe_origin          = "rtp.${local.dns_zone}"
  internal_domain_suffix = "internal"

  # Default Domain Resource Group
  compute_rg        = "${local.project}-compute-rg"
  data_rg_name      = "${local.project}-data-rg"
  domain_kv_name    = "${local.project}-kv"
  domain_kv_rg_name = "${local.project}-security-rg"

  # RTP Storage Account
  rtp_storage_account_name       = "cstar${var.env_short}${var.location_short}srtpsa"
  rtp_share_storage_account_name = replace("${local.project}-share-sa", "-", "")

  # MC Shared URL
  mc_shared_base_url = "https://api-mcshared.${local.dns_zone}/auth-itn/realms/srtp"
  api_context_path   = "rtp"
  api_ingress_url    = "${var.domain}.${var.location_short}.${local.internal_domain_suffix}.${local.dns_zone}"
  api_service_url    = "https://${local.api_ingress_url}"

  # SelfCare Webhook
  selfcare_issuer            = "https://${var.env != "prod" ? "${var.env}." : ""}selfcare.pagopa.it"
  selfcare_openid_config_url = "https://${data.azurerm_storage_account.share_storage.primary_web_host}/selfcare/openid-configuration.json"
  selfcare_product_id        = "prod-rtp"
  selfcare_subject           = "prod-rtp"

  # rtp-service-provider (v1) must not expose the EPC 4.0-only paths, so we derive its
  # import content by stripping them from the parsed v2 spec, instead of templating
  # conditionals into the source YAML.
  send_openapi_v2_only_paths = ["/rtps/status-update", "/rtps/status-update/cancel"]
  send_openapi_v2            = templatefile("./api/pagopa/send.openapi.yaml", {})
  send_openapi_v2_doc        = yamldecode(local.send_openapi_v2)
  send_openapi_v1 = yamlencode(merge(local.send_openapi_v2_doc, {
    paths = { for path_key, path_item in lookup(local.send_openapi_v2_doc, "paths") : path_key => path_item if !contains(local.send_openapi_v2_only_paths, path_key) }
  }))

  callback_openapi_v1 = templatefile("./api/epc/callback.openapi.yaml", {})
  callback_openapi_v2 = templatefile("./api/epc/callback_v4.0.openapi.yaml", {})

  apis = merge({
    # RTP Activation
    rtp-activation = {
      display_name          = "RTP ITN Activation API"
      description           = "RTP ITN Activation API"
      path                  = "${local.api_context_path}/activation"
      revision              = "1"
      version               = "v1"
      protocols             = ["https"]
      service_url           = "${local.api_service_url}/rtpactivator/"
      subscription_required = false
      product               = "srtp"
      import_descriptor = {
        content_format = "openapi"
        content_value  = templatefile("./api/pagopa/activation.yaml", {})
      }
      version_set = {
        name                = "${var.env_short}-rtp-activation-api-v2"
        display_name        = "RTP ITN Activation API"
        versioning_scheme   = "Header"
        version_header_name = "Version"
      }
      api_policy = {
        xml_content = templatefile("./api/pagopa/activation_base_policy.xml", {
          fragment_id         = "rtp-validate-token-mcshared-v2"
          backend_fragment_id = "backend-retry"
        })
      }
      api_diagnostic = {
        name                      = "applicationinsights"
        sampling_percentage       = 100.0
        always_log_errors         = true
        log_client_ip             = true
        verbosity                 = "information"
        http_correlation_protocol = "W3C"
        headers_to_log            = ["RequestId", "X-JWT-Subject"]
      }
    }

    # RTP Payees
    rtp-payees = {
      display_name          = "RTP ITN Payees API"
      description           = "RTP ITN Payees API"
      path                  = "${local.api_context_path}/payees/consents"
      revision              = "1"
      version               = "v1"
      protocols             = ["https"]
      service_url           = "${local.api_service_url}/rtpregistry/"
      subscription_required = false
      product               = "srtp"
      import_descriptor = {
        content_format = "openapi"
        content_value  = templatefile("./api/pagopa/payees.yaml", {})
      }
      version_set = {
        name                = "${var.env_short}-rtp-payees-api-v2"
        display_name        = "RTP ITN Payees API"
        versioning_scheme   = "Header"
        version_header_name = "Version"
      }
      api_policy = {
        xml_content = templatefile("./api/pagopa/payees_base_policy.xml", {
          fragment_id         = "rtp-validate-token-mcshared-v2"
          backend_fragment_id = "backend-retry"
        })
      }
      api_diagnostic = {
        name                      = "applicationinsights"
        sampling_percentage       = 100.0
        always_log_errors         = true
        log_client_ip             = true
        verbosity                 = "information"
        http_correlation_protocol = "W3C"
        headers_to_log            = ["RequestId", "X-JWT-Subject"]
      }
    }

    # RTP Payees Registry
    rtp-payees-registry = {
      description           = "RTP ITN Payees Registry API"
      display_name          = "RTP ITN Payees Registry API"
      path                  = "${local.api_context_path}/payees"
      revision              = "1"
      version               = "v1"
      protocols             = ["https"]
      service_url           = "https://api-rtp.${local.dns_zone}"
      subscription_required = false
      product               = "srtp"
      import_descriptor = {
        content_format = "openapi"
        content_value  = templatefile("./api/pagopa/payees_registry.yaml", {})
      }
      version_set = {
        name                = "${var.env_short}-rtp-payees-registry-v2"
        display_name        = "RTP Payees Registry API"
        versioning_scheme   = "Header"
        version_header_name = "Version"
      }
      api_policy = {
        xml_content = templatefile("./api/pagopa/payees_registry_base_policy.xml", {
          fragment_id = "rtp-validate-blob-storage-payees-token-mcshared-v2"
        })
      }
      api_diagnostic = {
        name                      = "applicationinsights"
        sampling_percentage       = 100.0
        always_log_errors         = true
        log_client_ip             = true
        verbosity                 = "information"
        http_correlation_protocol = "W3C"
        headers_to_log            = ["RequestId", "X-JWT-Subject"]
      }
    }

    # RTP CALLBACK v1
    rtp-callback = {
      description           = "RTP ITN CALLBACK API"
      display_name          = "RTP ITN CALLBACK API"
      path                  = "${local.api_context_path}/cb"
      revision              = "1"
      version               = "v1"
      protocols             = ["https"]
      service_url           = "${local.api_service_url}/rtpsender/"
      subscription_required = false
      product               = "srtp"
      import_descriptor = {
        content_format = "openapi"
        content_value  = local.callback_openapi_v1
      }
      version_set = {
        name              = "${var.env_short}-rtp-callback-v2"
        display_name      = "RTP ITN CALLBACK API"
        versioning_scheme = "Segment"
      }
      api_policy = {
        xml_content = file("./api/epc/callback_policy.xml")
      }
    }

    # RTP CALLBACK v2 — same version_set as v1, APIM routes natively via the /v2 path segment
    rtp-callback-v2 = {
      description           = "RTP ITN CALLBACK API v2"
      display_name          = "RTP ITN CALLBACK API"
      path                  = "${local.api_context_path}/cb"
      revision              = "1"
      version               = "v2"
      version_set_ref       = "rtp-callback"
      protocols             = ["https"]
      service_url           = "${local.api_service_url}/rtpsenderv2/"
      subscription_required = false
      product               = "srtp"
      import_descriptor = {
        content_format = "openapi"
        content_value  = local.callback_openapi_v2
      }
      api_policy = {
        xml_content = file("./api/epc/callback_policy.xml")
      }
    }

    # RTP Service Provider v1
    rtp-service-provider = {
      description           = "RTP ITN Service Provider API"
      display_name          = "RTP ITN Service Provider API"
      path                  = local.api_context_path
      revision              = "1"
      version               = "v1"
      protocols             = ["https"]
      service_url           = "${local.api_service_url}/rtpsender/"
      subscription_required = false
      product               = "srtp"
      import_descriptor = {
        content_format = "openapi"
        content_value  = local.send_openapi_v1
      }
      version_set = {
        name                = "${var.env_short}-rtp-service-provider-v2"
        display_name        = "RTP ITN Service Provider API"
        versioning_scheme   = "Header"
        version_header_name = "Version"
      }
      api_policy = {
        xml_content = templatefile("./api/pagopa/send_base_policy.xml", {
          backend_fragment_id = "backend-retry"
        })
      }
      api_diagnostic = {
        name                      = "applicationinsights"
        sampling_percentage       = 100.0
        always_log_errors         = true
        log_client_ip             = true
        verbosity                 = "information"
        http_correlation_protocol = "W3C"
        headers_to_log            = ["RequestId", "X-JWT-Subject", "Version"]
      }
    }

    # RTP Service Provider v2 — same version_set as v1, APIM routes natively via Version header
    rtp-service-provider-v2 = {
      description           = "RTP ITN Service Provider API v2"
      display_name          = "RTP ITN Service Provider API"
      path                  = local.api_context_path
      revision              = "1"
      version               = "v2"
      protocols             = ["https"]
      service_url           = "${local.api_service_url}/rtpsenderv2/"
      subscription_required = false
      product               = "srtp"
      version_set_ref       = "rtp-service-provider"
      import_descriptor = {
        content_format = "openapi"
        content_value  = local.send_openapi_v2
      }
      api_policy = {
        xml_content = templatefile("./api/pagopa/send_base_policy.xml", {
          backend_fragment_id = "backend-retry"
        })
      }
      api_diagnostic = {
        name                      = "applicationinsights"
        sampling_percentage       = 100.0
        always_log_errors         = true
        log_client_ip             = true
        verbosity                 = "information"
        http_correlation_protocol = "W3C"
        headers_to_log            = ["RequestId", "X-JWT-Subject", "Version"]
      }
    }

    # RTP Service Providers Registry
    rtp-service_providers-registry = {
      description           = "RTP ITN Service Providers Registry API"
      display_name          = "RTP ITN Service Providers Registry API"
      path                  = "${local.api_context_path}/service_providers"
      revision              = "1"
      version               = "v1"
      protocols             = ["https"]
      service_url           = "https://api-rtp.${local.dns_zone}"
      subscription_required = false
      product               = "srtp"
      import_descriptor = {
        content_format = "openapi"
        content_value  = templatefile("./api/pagopa/service_providers_registry.yaml", {})
      }
      version_set = {
        name                = "${var.env_short}-rtp-service_providers-registry-api-v2"
        display_name        = "RTP ITN Service Providers Registry API"
        versioning_scheme   = "Header"
        version_header_name = "Version"
      }
      api_policy = {
        xml_content = templatefile("./api/pagopa/service_providers_registry_base_policy.xml", {
          fragment_id = "rtp-validate-blob-storage-service-providers-token-mcshared-v2"
        })
      }
      api_diagnostic = {
        name                      = "applicationinsights"
        sampling_percentage       = 100.0
        always_log_errors         = true
        log_client_ip             = true
        verbosity                 = "information"
        http_correlation_protocol = "W3C"
        headers_to_log            = ["RequestId", "X-JWT-Subject"]
      }
    }

    # RTP Service Providers API and SelfCare Webhook
    rtp-service-providers = {
      description           = "RTP ITN Service Providers API"
      display_name          = "RTP ITN Service Providers API"
      path                  = "${local.api_context_path}/service-providers"
      revision              = "1"
      protocols             = ["https"]
      service_url           = "${local.api_service_url}/rtpregistry/"
      subscription_required = false
      # The SelfCare webhook operation requires this subscription; other operations do not.
      subscription_key_parameter_names = {
        header = "x-api-key"
        query  = "subscription-key"
      }
      product = "srtp"
      import_descriptor = {
        content_format = "openapi"
        content_value  = templatefile("./api/pagopa/service_providers.yaml", {})
      }
      api_policy = {
        xml_content = templatefile("./api/pagopa/service_providers_base_policy.xml", {
          backend_fragment_id = "backend-retry"
        })
      }
      api_diagnostic = {
        name                      = "applicationinsights"
        sampling_percentage       = 100.0
        always_log_errors         = true
        log_client_ip             = true
        verbosity                 = "information"
        http_correlation_protocol = "W3C"
        headers_to_log            = ["RequestId", "X-JWT-Subject", "Version", "X-Webhook-Notification-Id"]
      }
    }
    },
    { for k, v in {
      # RTP Mock v1 (EPC V3.1)
      rtp-mock = var.env_short == "p" ? null : {
        description           = "RTP ITN MOCK API EPC V3.1"
        display_name          = "RTP ITN MOCK API EPC V3.1"
        path                  = "${local.api_context_path}/mock"
        revision              = "1"
        version               = "v1"
        protocols             = ["https"]
        subscription_required = false
        product               = "srtp"
        import_descriptor = {
          content_format = "openapi"
          content_value  = templatefile("./api/epc/EPC133-22_v3.1_SRTP_spec.openapi.yaml", {})
        }
        version_set = {
          name              = "${var.env_short}-rtp-mock-epc"
          display_name      = "RTP ITN MOCK API EPC"
          versioning_scheme = "Segment"
        }
      }

      # RTP Mock v2 (EPC V4.0.1)
      rtp-mock-v4 = var.env_short == "p" ? null : {
        description           = "RTP ITN MOCK API EPC V4.0.1"
        display_name          = "RTP ITN MOCK API EPC V4.0.1"
        path                  = "${local.api_context_path}/mock"
        revision              = "1"
        version               = "v2"
        version_set_ref       = "rtp-mock"
        protocols             = ["https"]
        subscription_required = false
        product               = "srtp"
        import_descriptor = {
          content_format = "openapi"
          content_value  = templatefile("./api/epc/EPC133-22 v4.0.1 - SRTP API YAML.yaml", {})
        }
      }

      # RTP GPD Message Processing Mock
      rtp-gpd-message-mock = var.env_short == "p" ? null : {
        description           = "RTP ITN GPD Message Mock API"
        display_name          = "RTP ITN GPD Message Mock API"
        path                  = "${local.api_context_path}/mock/gpd"
        revision              = "1"
        protocols             = ["https"]
        subscription_required = false
        product               = "srtp"
        import_descriptor = {
          content_format = "openapi"
          content_value  = templatefile("./api/pagopa/sender.openapi.yaml", {})
        }
      }

      # RTP Takeover Mock
      rtp-takeover-mock = var.env_short == "p" ? null : {
        description           = "RTP ITN MOCK API TAKEOVER"
        display_name          = "RTP ITN MOCK API TAKEOVER"
        path                  = "${local.api_context_path}/mock/takeover"
        revision              = "1"
        protocols             = ["https"]
        subscription_required = false
        product               = "srtp"
        import_descriptor = {
          content_format = "openapi"
          content_value  = templatefile("./api/pagopa/takeover.yaml", {})
        }
      }
    } : k => v if v != null }
  )
  products = {
    # SRTP
    srtp = {
      display_name          = "RTP ITN Request To Pay"
      description           = "RTP Request To Pay"
      subscription_required = false
      published             = true
      policy = templatefile("./api_product/base_policy.xml", {
        rtp_fe_origin = local.rtp_fe_origin,
        dev_origin    = var.env_short != "d" ? "" : "\n<origin>http://localhost:1234</origin>"
      })
      group = true
    }
  }

  policy_fragment = {
    rtp-validate-token-mcshared-v2 = {
      description = "rtp-validate-token-mcshared"
      format      = "xml"
      value = templatefile("./api_fragment/validate-token-mcshared.xml", {
        mc_shared_base_url = local.mc_shared_base_url
      })
    }
    rtp-validate-blob-storage-payees-token-mcshared-v2 = {
      description = "rtp-validate-blob-storage-payees-token-mcshared"
      format      = "xml"
      value = templatefile("./api_fragment/validate-token-payees-mcshared_blob_storage.xml", {
        mc_shared_base_url = local.mc_shared_base_url
        rtp_group_name     = "read_rtp_payees",
      })
    }
    rtp-validate-blob-storage-service-providers-token-mcshared-v2 = {
      description = "rtp-validate-blob-storage-service-providers-token-mcshared"
      format      = "xml"
      value = templatefile("./api_fragment/validate-token-service-providers-mcshared_blob_storage.xml", {
        mc_shared_base_url = local.mc_shared_base_url,
        rtp_group_name     = "read_service_registry"
      })
    },
    registry-access-logger = {
      description = "registry-access-logger"
      format      = "xml"
      value = templatefile("./api_fragment/registry-access-logger.xml", {
        mc_shared_base_url = local.mc_shared_base_url,
        apim_logger_name   = "${local.project}-apim-logger"
      })
    },
    backend-retry = {
      description = "Retry on backend connection failure"
      format      = "xml"
      value       = file("./api_fragment/backend-retry.xml")
    },
    log-failed-response = {
      description = "Log failed response body to Application Insights"
      format      = "xml"
      value       = file("./api_fragment/log-failed-response.xml")
    },
    rtp-validate-token-selfcare = {
      description = "Validates SelfCare RS256 JWT for Webhook"
      format      = "xml"
      value = templatefile("./api_fragment/validate-token-selfcare.xml", {
        selfcare_openid_config_url = local.selfcare_openid_config_url
        selfcare_issuer            = local.selfcare_issuer
        selfcare_product_id        = local.selfcare_product_id
        selfcare_subject           = local.selfcare_subject
      })
    },
    rtp-rate-limit-non-transient-errors = {
      description = "Rate limit repeated non-transient 4xx errors per client IP, operation and status code"
      format      = "xml"
      value = templatefile("./api_fragment/rate-limit-by-ip-and-status.xml", {
        rate_limit_calls          = var.activation_rate_limit_calls
        rate_limit_renewal_period = var.activation_rate_limit_renewal_period
      })
    }
  }

  api_operation_policy = merge(
    {
      activate = {
        api_name = "rtp-activation"
        xml_content = templatefile("./api/pagopa/activation_policy.xml", {
          rate_limit_fragment_id    = "rtp-rate-limit-non-transient-errors"
          rate_limit_calls          = var.activation_rate_limit_calls
          rate_limit_renewal_period = var.activation_rate_limit_renewal_period
        })
      }
      deleteActivation = {
        api_name = "rtp-activation"
        xml_content = templatefile("./api/pagopa/activation_policy.xml", {
          rate_limit_fragment_id    = "rtp-rate-limit-non-transient-errors"
          rate_limit_calls          = var.activation_rate_limit_calls
          rate_limit_renewal_period = var.activation_rate_limit_renewal_period
        })
      }
      takeoverActivation = {
        api_name = "rtp-activation"
        xml_content = templatefile("./api/pagopa/activation_policy.xml", {
          rate_limit_fragment_id    = "rtp-rate-limit-non-transient-errors"
          rate_limit_calls          = var.activation_rate_limit_calls
          rate_limit_renewal_period = var.activation_rate_limit_renewal_period
        })
      }
      getPayeesConsents = {
        api_name    = "rtp-payees"
        xml_content = templatefile("./api/pagopa/payees_policy.xml", {})
      }
      getPayees = {
        api_name = "rtp-payees-registry"
        xml_content = templatefile("./api/pagopa/payees_registry_get_policy.xml", {
          storage_account_name = local.rtp_storage_account_name
        })
      }
      createRtp = {
        api_name = "rtp-service-provider"
        xml_content = templatefile("./api/pagopa/send_policy.xml", {
          fragment_id = "rtp-validate-token-mcshared-v2",
          enableAuth  = var.enable_auth_send
        })
      }
      createRtp-v2 = {
        api_name     = "rtp-service-provider-v2"
        operation_id = "createRtp"
        xml_content = templatefile("./api/pagopa/send_policy.xml", {
          fragment_id = "rtp-validate-token-mcshared-v2",
          enableAuth  = var.enable_auth_send
        })
      }
      getServiceProviders = {
        api_name = "rtp-service_providers-registry"
        xml_content = templatefile("./api/pagopa/service_providers_registry_get_policy.xml", {
          storage_account_name = local.rtp_storage_account_name
        })
      }
      getServiceProvidersBackend = {
        api_name     = "rtp-service-providers"
        operation_id = "getServiceProviders"
        xml_content = templatefile("./api/pagopa/service_providers_policy.xml", {
          jwt_fragment_id = "rtp-validate-token-mcshared-v2"
        })
      }
      handleSelfcareWebhook = {
        api_name = "rtp-service-providers"
        xml_content = templatefile("./api/pagopa/service_providers_policy.xml", {
          jwt_fragment_id = "rtp-validate-token-selfcare"
        })
      }
    },
    { for k, v in {
      postRequestToPayRequests = var.env_short == "p" ? null : {
        api_name    = "rtp-mock"
        xml_content = file("./api/test/mock_policy_epc.xml")
      }
      postRequestToPayCancellationRequest = var.env_short == "p" ? null : {
        api_name    = "rtp-mock"
        xml_content = file("./api/test/mock_policy_epc_cancel.xml")
      }
      postRequestToPayRequests-v4 = var.env_short == "p" ? null : {
        api_name     = "rtp-mock-v4"
        operation_id = "postRequestToPayRequests"
        xml_content  = file("./api/test/mock_policy_epc_v4.xml")
      }
      postRequestToPayCancellationRequest-v4 = var.env_short == "p" ? null : {
        api_name     = "rtp-mock-v4"
        operation_id = "postRequestToPayCancellationRequest"
        xml_content  = file("./api/test/mock_policy_cancel_epc_v4.xml")
      }
      getRequestToPayStatusUpdate-v4 = var.env_short == "p" ? null : {
        api_name     = "rtp-mock-v4"
        operation_id = "getRequestToPayStatusUpdate"
        xml_content  = file("./api/test/mock_policy_status_update_epc_v4.xml")
      }
      getRequestToPayCancellationStatusUpdate-v4 = var.env_short == "p" ? null : {
        api_name     = "rtp-mock-v4"
        operation_id = "getRequestToPayCancellationStatusUpdate"
        xml_content  = file("./api/test/mock_policy_cancel_status_update_epc_v4.xml")
      }
      processGpdMessage = var.env_short == "p" ? null : {
        api_name    = "rtp-gpd-message-mock"
        xml_content = file("./api/test/mock_policy_gpd.xml")
      }
      notifyUserTakeover = var.env_short == "p" ? null : {
        api_name    = "rtp-takeover-mock"
        xml_content = file("./api/test/mock_policy_takeover.xml")
      }
    } : k => v if v != null }
  )

  subscription_keys = {
    selfcare-service-providers = {
      api_name     = "rtp-service-providers"
      display_name = "SelfCare Webhook Subscription Key"
      state        = "active"
      secret_name  = "selfcare-webhook-api-key"
    }
  }
}

locals {
  product = "${var.prefix}-${var.env_short}"
  project = "${var.prefix}-${var.env_short}-${var.location_short}-${var.domain}"

  apim_rg_name      = "cstar-${var.env_short}-api-rg"
  apim_name         = "cstar-${var.env_short}-apim"
  apim_logger_id    = "${data.azurerm_api_management.apim.id}/loggers/${local.project}-apim-logger"
  api_management_id = data.azurerm_api_management.apim.id

  ingress_load_balancer_https = "https://${var.domain}.${var.location_short}.internal${var.env == "prod" ? "" : ".${var.env}"}.${var.prefix}.pagopa.it"

  default_api_diagnostic = {
    name                      = "applicationinsights"
    sampling_percentage       = var.apim_sampling_percentage
    always_log_errors         = true
    log_client_ip             = false
    verbosity                 = "information"
    http_correlation_protocol = "W3C"

    frontend_request = {
      headers_to_log = ["RequestId", "X-JWT-Subject"]
      data_masking = [
        {
          query_params = [
            {
              mode  = "Hide"
              value = "*"
            }
          ]
        }
      ]
    }
  }

  products = {
    emd_api_send_product = {
      display_name          = "EMD-SEND-PRODUCT"
      description           = "EMD Product for message sending and citizen consent management"
      subscription_required = false
      published             = true
      policy = templatefile("./api_product/emd/policy_send.xml", {
        rate_limit_emd = var.rate_limit_emd_message
      })
      groups = ["developers"]
      group  = true
    }
    emd_api_tpp_product = {
      display_name          = "EMD-TPP-PRODUCT"
      description           = "EMD Product dedicated to Third Party Providers (TPP) integration"
      subscription_required = false
      published             = true
      policy = templatefile("./api_product/emd/policy_tpp.xml", {
        rate_limit_emd = var.rate_limit_emd_product
      })
      groups = ["developers"]
    }
    emd_api_pagopa_product = {
      display_name          = "EMD-PAGOPA-PRODUCT"
      description           = "EMD Product for PagoPA internal services and institutional operations"
      subscription_required = false
      published             = true
      policy = templatefile("./api_product/emd/policy_pagopa.xml", {
        rate_limit_emd = var.rate_limit_emd_product
      })
      groups = ["developers"]
    }
    emd_api_retrieval_product = {
      display_name          = "EMD-RETRIEVAL-PRODUCT"
      description           = "EMD Product for message/payment retrieval and deep-link generation"
      subscription_required = false
      published             = true
      policy = templatefile("./api_product/emd/policy_retrieval.xml", {
        rate_limit_emd = var.rate_limit_emd_product
      })
      groups = ["developers"]
    }
    emd_api_backoffice_product = {
      display_name          = "EMD-BACKOFFICE-PRODUCT"
      description           = "EMD Product for external backoffice operations (TPP frontend)"
      subscription_required = false
      published             = true
      policy = templatefile("./api_product/emd/policy_backoffice.xml", {
        rate_limit_emd = var.rate_limit_emd_product
      })
      groups = ["developers"]
    }
    emd_api_backoffice_internal_product = {
      display_name          = "EMD-BACKOFFICE-INTERNAL-PRODUCT"
      description           = "EMD Product for internal backoffice operations (PagoPA operator frontend)"
      subscription_required = false
      published             = true
      policy = templatefile("./api_product/emd/policy_backoffice_internal.xml", {
        rate_limit_emd = var.rate_limit_emd_product
      })
      groups = ["developers"]
    }
  }

  product_group_assignments = {
    for assignment in flatten([
      for product_key, product in local.products : [
        for group_name in lookup(product, "groups", []) : {
          id          = "${product_key}-${group_name}"
          product_key = product_key
          group_name  = group_name
        }
      ]
    ]) : assignment.id => assignment
  }

  apis = {
    emd_tpp = {
      name                  = "${var.env_short}-emd-tpp"
      description           = "EMD TPP"
      display_name          = "EMD TPP API"
      path                  = "emd/tpp"
      protocols             = ["https"]
      revision              = "1"
      subscription_required = false
      products              = ["emd_api_pagopa_product"]
      service_url           = "${local.ingress_load_balancer_https}/emdtpp/emd/tpp"
      import_descriptor = {
        content_format = "openapi"
        content_value  = file("./api/emd_tpp/openapi.emd.int.tpp.yml")
      }
      api_policy = {
        xml_content = file("./api/base_policy.xml")
      }
      api_diagnostic = local.default_api_diagnostic
    }
    emd_citizen = {
      name                  = "${var.env_short}-emd-citizen"
      description           = "EMD CITIZEN INTERNAL (for PPA)"
      display_name          = "EMD CITIZEN INTERNAL (for PPA) API"
      path                  = "emd/citizen"
      protocols             = ["https"]
      revision              = "1"
      subscription_required = false
      products              = ["emd_api_pagopa_product"]
      service_url           = "${local.ingress_load_balancer_https}/emdcitizen/emd/citizen"
      import_descriptor = {
        content_format = "openapi"
        content_value  = file("./api/emd_citizen/openapi.emd.int.citizen.yml")
      }
      api_policy = {
        xml_content = file("./api/base_policy.xml")
      }
      api_diagnostic = local.default_api_diagnostic
    }
    emd_message_core = {
      name                  = "${var.env_short}-emd-message-core"
      description           = "EMD MESSAGE CORE"
      display_name          = "EMD MESSAGE CORE API"
      path                  = "emd/message-core"
      protocols             = ["https"]
      revision              = "1"
      subscription_required = false
      products              = ["emd_api_send_product"]
      service_url           = "${local.ingress_load_balancer_https}/emdmessagecore/emd/message-core"
      import_descriptor = {
        content_format = "openapi"
        content_value  = file("./api/emd_message_core/openapi.emd.int.message.yml")
      }
      api_policy = {
        xml_content = file("./api/base_policy.xml")
      }
      api_diagnostic = local.default_api_diagnostic
    }
    emd_notifier_sender = {
      name                  = "${var.env_short}-emd-notifier-sender"
      description           = "EMD NOTIFIER SENDER"
      display_name          = "EMD NOTIFIER SENDER API"
      path                  = "emd/notifier-sender"
      protocols             = ["https"]
      revision              = "1"
      subscription_required = false
      products              = ["emd_api_pagopa_product"]
      service_url           = "${local.ingress_load_balancer_https}/emdnotifiersender/emd/notifier-sender"
      import_descriptor = {
        content_format = "openapi"
        content_value  = file("./api/emd_notifier_sender/openapi.emd.notifier.sender.yml")
      }
      api_policy = {
        xml_content = file("./api/base_policy.xml")
      }
      api_diagnostic = local.default_api_diagnostic
    }
    emd_payment_core = {
      name                  = "${var.env_short}-emd-payment-core"
      description           = "EMD PAYMENT CORE"
      display_name          = "EMD PAYMENT CORE API"
      path                  = "emd/payment"
      protocols             = ["https"]
      revision              = "1"
      subscription_required = false
      products              = ["emd_api_retrieval_product"]
      service_url           = "${local.ingress_load_balancer_https}/emdpaymentcore/emd/payment"
      import_descriptor = {
        content_format = "openapi"
        content_value  = file("./api/emd_payment_core/openapi.emd.ext.payment.yml")
      }
      api_policy = {
        xml_content = file("./api/base_policy.xml")
      }
      api_diagnostic = local.default_api_diagnostic
    }
    emd_citizen_for_tpp = {
      name                  = "${var.env_short}-emd-citizen-for-tpp"
      description           = "EMD CITIZEN OP. FOR TPP"
      display_name          = "EMD CITIZEN OP. FOR TPP API"
      path                  = "emd/mil/citizen"
      protocols             = ["https"]
      revision              = "1"
      subscription_required = false
      products              = ["emd_api_tpp_product"]
      service_url           = "${local.ingress_load_balancer_https}/emdcitizen/emd/citizen"
      import_descriptor = {
        content_format = "openapi"
        content_value  = file("./api/emd_citizen_for_tpp/openapi.emd.ext.citizen.yml")
      }
      api_policy = {
        xml_content = file("./api/base_policy.xml")
      }
      api_diagnostic = local.default_api_diagnostic
    }
    emd_tpp_testing = {
      name                  = "${var.env_short}-emd-tpp-testing"
      description           = "EMD TPP NETWORK TESTING"
      display_name          = "EMD TPP NETWORK TESTING API"
      path                  = "emd/mil/tpp"
      protocols             = ["https"]
      revision              = "1"
      subscription_required = false
      products              = ["emd_api_tpp_product"]
      service_url           = "${local.ingress_load_balancer_https}/emdtpp/emd/tpp"
      import_descriptor = {
        content_format = "openapi"
        content_value  = file("./api/emd_tpp_testing/openapi.emd.ext.tpp.yml")
      }
      api_policy = {
        xml_content = file("./api/base_policy.xml")
      }
      api_diagnostic = local.default_api_diagnostic
    }
    emd_backoffice = {
      name                  = "${var.env_short}-emd-backoffice"
      description           = "EMD BACKOFFICE (external - TPP frontend)"
      display_name          = "EMD BACKOFFICE API"
      path                  = "emd/backoffice"
      protocols             = ["https"]
      revision              = "1"
      subscription_required = false
      products              = ["emd_api_backoffice_product"]
      service_url           = "${local.ingress_load_balancer_https}/emd-ar-backoffice-bff/emd/backoffice"
      import_descriptor = {
        content_format = "openapi"
        content_value  = file("./api/emd_backoffice/openapi.emd.int.backoffice.yml")
      }
      api_policy = {
        xml_content = templatefile("./api/base_policy_cors.xml", {
          mdcBackofficeUrl = var.mdc_backoffice_url
        })
      }
      api_diagnostic = local.default_api_diagnostic
    }
    emd_backoffice_internal = {
      name                  = "${var.env_short}-emd-backoffice-internal"
      description           = "EMD BACKOFFICE INTERNAL (PagoPA operator frontend)"
      display_name          = "EMD BACKOFFICE INTERNAL API"
      path                  = "emd/backoffice-internal"
      protocols             = ["https"]
      revision              = "1"
      subscription_required = false
      products              = ["emd_api_backoffice_internal_product"]
      service_url           = "${local.ingress_load_balancer_https}/emd-ar-backoffice-bff/emd/backoffice"
      import_descriptor = {
        content_format = "openapi"
        content_value  = file("./api/emd_backoffice_internal/openapi.emd.int.backoffice.internal.yml")
      }
      api_policy = {
        # API-level policy: CORS + extract roles from the internal Keycloak token.
        xml_content = templatefile("./api/emd_backoffice_internal/api-policy.xml.tpl", {
          mdcBackofficeInternalUrl = var.mdc_backoffice_internal_url
        })
      }
      api_diagnostic = local.default_api_diagnostic
    }
  }

  policy_fragment = {
    "emd-validate-token-mdc" = {
      description = "emd-validate-token-mdc"
      format      = "rawxml"
      value = templatefile("./api_fragment/validate-token-mdc.xml", {
        keycloakOpenidUrl = var.keycloak_openid_url
        keycloakIssuerUrl = var.keycloak_issuer_url
      })
    }
    "emd-validate-token-keycloak" = {
      description = "emd-validate-token-keycloak"
      format      = "rawxml"
      value = templatefile("./api_fragment/validate-token-keycloak.xml", {
        keycloakOpenidUrl = var.keycloak_openid_url
        keycloakIssuerUrl = var.keycloak_issuer_url
      })
    },
    emd-retry-on-backend-connection-failure = {
      description = "Retry on backend connection failure"
      format      = "rawxml"
      value       = file("./api_fragment/retry-on-backend-connection-failure.xml")
    }
    "emd-backoffice-internal-authorize-operator-any" = {
      description = "RBAC (backoffice internal): authorize any operator role (operator-read, operator-write, operator-admin)"
      format      = "rawxml"
      value       = file("./api_fragment/emd-backoffice-internal-authorize-operator-any.xml")
    }
    "emd-backoffice-internal-authorize-operator-write" = {
      description = "RBAC (backoffice internal): authorize operator-write or operator-admin only"
      format      = "rawxml"
      value       = file("./api_fragment/emd-backoffice-internal-authorize-operator-write.xml")
    }
    "emd-backoffice-internal-authorize-operator-admin" = {
      description = "RBAC (backoffice internal): authorize operator-admin only"
      format      = "rawxml"
      value       = file("./api_fragment/emd-backoffice-internal-authorize-operator-admin.xml")
    }
  }

  api_operation_policy = {
    emd_notifier_sender_retryMessage = {
      api_name     = "emd_notifier_sender"
      operation_id = "retryMessage"
      xml_content = templatefile("./api/emd_notifier_sender/post-retry-message.xml.tpl", {
        ingress_load_balancer_hostname = local.ingress_load_balancer_https
      })
    }
    emd_tpp_save = {
      api_name     = "emd_tpp"
      operation_id = "save"
      xml_content = templatefile("./api/emd_tpp/post-save-tpp-policy.xml.tpl", {
        ingress_load_balancer_hostname = local.ingress_load_balancer_https
      })
    }
    emd_tpp_updateTppDetails = {
      api_name     = "emd_tpp"
      operation_id = "updateTppDetails"
      xml_content = templatefile("./api/emd_tpp/put-update-tpp-detail-policy.xml.tpl", {
        ingress_load_balancer_hostname = local.ingress_load_balancer_https
      })
    }
    emd_tpp_patchTppDetails = {
      api_name     = "emd_tpp"
      operation_id = "patchTppDetails"
      xml_content = templatefile("./api/emd_tpp/patch-update-tpp-detail-policy.xml.tpl", {
        ingress_load_balancer_hostname = local.ingress_load_balancer_https
      })
    }
    emd_tpp_updateTokenSection = {
      api_name     = "emd_tpp"
      operation_id = "updateTokenSection"
      xml_content = templatefile("./api/emd_tpp/put-update-token-section-policy.xml.tpl", {
        ingress_load_balancer_hostname = local.ingress_load_balancer_https
      })
    }
    emd_tpp_updateState = {
      api_name     = "emd_tpp"
      operation_id = "updateState"
      xml_content = templatefile("./api/emd_tpp/put-update-tpp-consent-policy.xml.tpl", {
        ingress_load_balancer_hostname = local.ingress_load_balancer_https
      })
    }
    emd_tpp_getTppDetails = {
      api_name     = "emd_tpp"
      operation_id = "getTppDetails"
      xml_content = templatefile("./api/emd_tpp/get-tpp-detail.xml.tpl", {
        ingress_load_balancer_hostname = local.ingress_load_balancer_https
      })
    }
    emd_tpp_getTokenSection = {
      api_name     = "emd_tpp"
      operation_id = "getTokenSection"
      xml_content = templatefile("./api/emd_tpp/get-token-section.xml.tpl", {
        ingress_load_balancer_hostname = local.ingress_load_balancer_https
      })
    }
    emd_tpp_updateIsPaymentEnabled = {
      api_name     = "emd_tpp"
      operation_id = "updateIsPaymentEnabled"
      xml_content = templatefile("./api/emd_tpp/put-update-payment-enabled.xml.tpl", {
        ingress_load_balancer_hostname = local.ingress_load_balancer_https
      })
    }
    emd_tpp_getAllWhitelistRecipientId = {
      api_name     = "emd_tpp"
      operation_id = "getAllWhitelistRecipientId"
      xml_content = templatefile("./api/emd_tpp/get-whitelists.xml.tpl", {
        ingress_load_balancer_hostname = local.ingress_load_balancer_https
      })
    }
    emd_tpp_getTppWhitelistRecipientId = {
      api_name     = "emd_tpp"
      operation_id = "getTppWhitelistRecipientId"
      xml_content = templatefile("./api/emd_tpp/get-whitelist.xml.tpl", {
        ingress_load_balancer_hostname = local.ingress_load_balancer_https
      })
    }
    emd_tpp_insertRecipientIdOnWhitelist = {
      api_name     = "emd_tpp"
      operation_id = "insertRecipientIdOnWhitelist"
      xml_content = templatefile("./api/emd_tpp/post-add-recipient-to-whitelist.xml.tpl", {
        ingress_load_balancer_hostname = local.ingress_load_balancer_https
      })
    }
    emd_tpp_removeRecipientIdOnWhitelist = {
      api_name     = "emd_tpp"
      operation_id = "removeRecipientIdOnWhitelist"
      xml_content = templatefile("./api/emd_tpp/delete-recipient-from-whitelist.xml.tpl", {
        ingress_load_balancer_hostname = local.ingress_load_balancer_https
      })
    }
    emd_tpp_updateRecipientIdOnWhitelist = {
      api_name     = "emd_tpp"
      operation_id = "updateRecipientIdOnWhitelist"
      xml_content = templatefile("./api/emd_tpp/put-update-whitelist.xml.tpl", {
        ingress_load_balancer_hostname = local.ingress_load_balancer_https
      })
    }
    emd_citizen_saveCitizenConsent = {
      api_name     = "emd_citizen"
      operation_id = "saveCitizenConsent"
      xml_content = templatefile("./api/emd_citizen/post-insert-citizen-consent-policy.xml.tpl", {
        ingress_load_balancer_hostname = local.ingress_load_balancer_https
      })
    }
    emd_citizen_stateSwitch = {
      api_name     = "emd_citizen"
      operation_id = "stateSwitch"
      xml_content = templatefile("./api/emd_citizen/put-update-citizen-consent-policy.xml.tpl", {
        ingress_load_balancer_hostname = local.ingress_load_balancer_https
      })
    }
    emd_citizen_getCitizenConsentStatus = {
      api_name     = "emd_citizen"
      operation_id = "getCitizenConsentStatus"
      xml_content = templatefile("./api/emd_citizen/get-citizen-consent-status-policy.xml.tpl", {
        ingress_load_balancer_hostname = local.ingress_load_balancer_https
      })
    }
    emd_citizen_getCitizenConsentsList = {
      api_name     = "emd_citizen"
      operation_id = "getCitizenConsentsList"
      xml_content = templatefile("./api/emd_citizen/get-citizen-consent-list-policy.xml.tpl", {
        ingress_load_balancer_hostname = local.ingress_load_balancer_https
      })
    }
    emd_citizen_getCitizenConsentsListEnabled = {
      api_name     = "emd_citizen"
      operation_id = "getCitizenConsentsListEnabled"
      xml_content = templatefile("./api/emd_citizen/get-citizen-consent-enabled-list-policy.xml.tpl", {
        ingress_load_balancer_hostname = local.ingress_load_balancer_https
      })
    }
    emd_citizen_getCitizenEnabled = {
      api_name     = "emd_citizen"
      operation_id = "getCitizenEnabled"
      xml_content = templatefile("./api/emd_citizen/get-citizen-consent-enabled-policy.xml.tpl", {
        ingress_load_balancer_hostname = local.ingress_load_balancer_https
      })
    }
    emd_message_core_submitMessage = {
      api_name     = "emd_message_core"
      operation_id = "submitMessage"
      xml_content = templatefile("./api/emd_message_core/post-send-courtesy-message-policy.xml.tpl", {
        ingress_load_balancer_hostname = local.ingress_load_balancer_https
      })
    }
    emd_payment_core_retrievalTokens = {
      api_name     = "emd_payment_core"
      operation_id = "retrievalTokens"
      xml_content = templatefile("./api/emd_payment_core/post-save-retrieval-payload.xml.tpl", {
        ingress_load_balancer_hostname = local.ingress_load_balancer_https
      })
    }
    emd_payment_core_getRetrieval = {
      api_name     = "emd_payment_core"
      operation_id = "getRetrieval"
      xml_content = templatefile("./api/emd_payment_core/get-retrieval-payload.xml.tpl", {
        ingress_load_balancer_hostname = local.ingress_load_balancer_https
      })
    }
    emd_payment_core_generateDeepLink = {
      api_name     = "emd_payment_core"
      operation_id = "generateDeepLink"
      xml_content = templatefile("./api/emd_payment_core/generate-deeplink.xml.tpl", {
        ingress_load_balancer_hostname = local.ingress_load_balancer_https
      })
    }
    emd_citizen_for_tpp_saveCitizenConsent = {
      api_name     = "emd_citizen_for_tpp"
      operation_id = "saveCitizenConsent"
      xml_content = templatefile("./api/emd_citizen_for_tpp/post-insert-citizen-consent-policy.xml.tpl", {
        ingress_load_balancer_hostname = local.ingress_load_balancer_https
      })
    }
    emd_citizen_for_tpp_stateSwitch = {
      api_name     = "emd_citizen_for_tpp"
      operation_id = "stateSwitch"
      xml_content = templatefile("./api/emd_citizen_for_tpp/put-update-citizen-consent-policy.xml.tpl", {
        ingress_load_balancer_hostname = local.ingress_load_balancer_https
      })
    }
    emd_citizen_for_tpp_getCitizenConsentStatus = {
      api_name     = "emd_citizen_for_tpp"
      operation_id = "getCitizenConsentStatus"
      xml_content = templatefile("./api/emd_citizen_for_tpp/get-citizen-consent-status-policy.xml.tpl", {
        ingress_load_balancer_hostname = local.ingress_load_balancer_https
      })
    }
    emd_citizen_for_tpp_getCitizenEnabled = {
      api_name     = "emd_citizen_for_tpp"
      operation_id = "getCitizenEnabled"
      xml_content = templatefile("./api/emd_citizen_for_tpp/get-citizen-consent-enabled-policy.xml.tpl", {
        ingress_load_balancer_hostname = local.ingress_load_balancer_https
      })
    }
    emd_tpp_testing_getNetworkConnection = {
      api_name     = "emd_tpp_testing"
      operation_id = "getNetworkConnection"
      xml_content = templatefile("./api/emd_tpp_testing/get-network-connection.xml.tpl", {
        ingress_load_balancer_hostname = local.ingress_load_balancer_https
      })
    }
    emd_backoffice_getToken = {
      api_name     = "emd_backoffice"
      operation_id = "getToken"
      xml_content = templatefile("./api/emd_backoffice/get-token.xml.tpl", {
        ingress_load_balancer_hostname = local.ingress_load_balancer_https
      })
    }
    emd_backoffice_getTppByEntityId = {
      api_name     = "emd_backoffice"
      operation_id = "getTppByEntityId"
      xml_content = templatefile("./api/emd_backoffice/get-tpp-by-entity-id.xml.tpl", {
        ingress_load_balancer_hostname = local.ingress_load_balancer_https
      })
    }
    emd_backoffice_patchTpp = {
      api_name     = "emd_backoffice"
      operation_id = "patchTpp"
      xml_content = templatefile("./api/emd_backoffice/patch-tpp.xml.tpl", {
        ingress_load_balancer_hostname = local.ingress_load_balancer_https
      })
    }
    emd_backoffice_saveTpp = {
      api_name     = "emd_backoffice"
      operation_id = "saveTpp"
      xml_content = templatefile("./api/emd_backoffice/post-save-tpp.xml.tpl", {
        ingress_load_balancer_hostname = local.ingress_load_balancer_https
      })
    }
    emd_backoffice_getTppCredentials = {
      api_name     = "emd_backoffice"
      operation_id = "getTppCredentials"
      xml_content = templatefile("./api/emd_backoffice/get-tpp-credentials.xml.tpl", {
        ingress_load_balancer_hostname = local.ingress_load_balancer_https
      })
    }
    emd_backoffice_updateTppCredentials = {
      api_name     = "emd_backoffice"
      operation_id = "updateTppCredentials"
      xml_content = templatefile("./api/emd_backoffice/put-tpp-credentials.xml.tpl", {
        ingress_load_balancer_hostname = local.ingress_load_balancer_https
      })
    }
    emd_backoffice_getTppCredentialsPagopa = {
      api_name     = "emd_backoffice"
      operation_id = "getTppCredentialsPagopa"
      xml_content = templatefile("./api/emd_backoffice/get-tpp-credentials-pagopa.xml.tpl", {
        ingress_load_balancer_hostname = local.ingress_load_balancer_https
      })
    }
    emd_backoffice_internal_getSearchTpp = {
      api_name     = "emd_backoffice_internal"
      operation_id = "getSearchTpp"
      xml_content = templatefile("./api/emd_backoffice_internal/get-search-tpp.xml.tpl", {
        ingress_load_balancer_hostname = local.ingress_load_balancer_https
      })
    }
    emd_backoffice_internal_getTppByEntityId = {
      api_name     = "emd_backoffice_internal"
      operation_id = "getTppByEntityId"
      xml_content = templatefile("./api/emd_backoffice_internal/get-tpp-by-entity-id.xml.tpl", {
        ingress_load_balancer_hostname = local.ingress_load_balancer_https
      })
    }
    emd_backoffice_internal_updateTppState = {
      api_name     = "emd_backoffice_internal"
      operation_id = "updateTppState"
      xml_content = templatefile("./api/emd_backoffice_internal/put-tpp-state.xml.tpl", {
        ingress_load_balancer_hostname = local.ingress_load_balancer_https
      })
    }
    emd_backoffice_internal_updateTppIsPaymentEnabled = {
      api_name     = "emd_backoffice_internal"
      operation_id = "updateTppIsPaymentEnabled"
      xml_content = templatefile("./api/emd_backoffice_internal/put-tpp-isPaymentEnabled.xml.tpl", {
        ingress_load_balancer_hostname = local.ingress_load_balancer_https
      })
    }
    emd_backoffice_internal_insertRecipientIdOnWhitelist = {
      api_name     = "emd_backoffice_internal"
      operation_id = "insertRecipientIdOnWhitelist"
      xml_content = templatefile("./api/emd_backoffice_internal/post-recipient-whitelist.xml.tpl", {
        ingress_load_balancer_hostname = local.ingress_load_balancer_https
      })
    }
    emd_backoffice_internal_removeRecipientIdOnWhitelist = {
      api_name     = "emd_backoffice_internal"
      operation_id = "removeRecipientIdOnWhitelist"
      xml_content = templatefile("./api/emd_backoffice_internal/delete-recipient-whitelist.xml.tpl", {
        ingress_load_balancer_hostname = local.ingress_load_balancer_https
      })
    }
    emd_backoffice_internal_updateRecipientIdOnWhitelist = {
      api_name     = "emd_backoffice_internal"
      operation_id = "updateRecipientIdOnWhitelist"
      xml_content = templatefile("./api/emd_backoffice_internal/put-tpp-whitelist.xml.tpl", {
        ingress_load_balancer_hostname = local.ingress_load_balancer_https
      })
    }
    emd_backoffice_internal_testAuthConnection = {
      api_name     = "emd_backoffice_internal"
      operation_id = "testAuthConnection"
      xml_content = templatefile("./api/emd_backoffice_internal/get-tpp-auth-connection.xml.tpl", {
        ingress_load_balancer_hostname = local.ingress_load_balancer_https
      })
    }
    emd_backoffice_internal_validateTemplate = {
      api_name     = "emd_backoffice_internal"
      operation_id = "getValidateTemplate"
      xml_content = templatefile("./api/emd_backoffice_internal/get-validate-template.xml.tpl", {
        ingress_load_balancer_hostname = local.ingress_load_balancer_https
      })
    }
    emd_backoffice_internal_getSearchMessage = {
      api_name     = "emd_backoffice_internal"
      operation_id = "getSearchMessage"
      xml_content = templatefile("./api/emd_backoffice_internal/get-search-message.xml.tpl", {
        ingress_load_balancer_hostname = local.ingress_load_balancer_https
      })
    }
    emd_backoffice_internal_getSearchPaymentAttempts = {
      api_name     = "emd_backoffice_internal"
      operation_id = "getSearchPaymentAttempts"
      xml_content = templatefile("./api/emd_backoffice_internal/get-search-payment-attempts.xml.tpl", {
        ingress_load_balancer_hostname = local.ingress_load_balancer_https
      })
    }
    emd_backoffice_internal_getPaymentAttemptByTppIdAndIun = {
      api_name     = "emd_backoffice_internal"
      operation_id = "getPaymentAttemptByTppIdAndIun"
      xml_content = templatefile("./api/emd_backoffice_internal/get-payment-attempt-by-tpp-id-and-iun.xml.tpl", {
        ingress_load_balancer_hostname = local.ingress_load_balancer_https
      })
    }
    emd_backoffice_internal_retryNotifierMessage = {
      api_name     = "emd_backoffice_internal"
      operation_id = "retryNotifierMessage"
      xml_content = templatefile("./api/emd_backoffice_internal/post-retry-notifier-message.xml.tpl", {
        ingress_load_balancer_hostname = local.ingress_load_balancer_https
      })
    }
    emd_backoffice_internal_getSearchCitizen = {
      api_name     = "emd_backoffice_internal"
      operation_id = "getSearchCitizen"
      xml_content = templatefile("./api/emd_backoffice_internal/get-search-citizen.xml.tpl", {
        ingress_load_balancer_hostname = local.ingress_load_balancer_https
      })
    }
    emd_backoffice_internal_postSearchCitizenConsents = {
      api_name     = "emd_backoffice_internal"
      operation_id = "postSearchCitizenConsents"
      xml_content = templatefile("./api/emd_backoffice_internal/post-search-citizen-consents.xml.tpl", {
        ingress_load_balancer_hostname = local.ingress_load_balancer_https
      })
    }
    emd_backoffice_internal_toggleCitizenConsent = {
      api_name     = "emd_backoffice_internal"
      operation_id = "toggleCitizenConsent"
      xml_content = templatefile("./api/emd_backoffice_internal/put-toggle-citizen-consent.xml.tpl", {
        ingress_load_balancer_hostname = local.ingress_load_balancer_https
      })
    }
    emd_backoffice_internal_deleteCitizenConsentAggregate = {
      api_name     = "emd_backoffice_internal"
      operation_id = "deleteCitizenConsentAggregate"
      xml_content = templatefile("./api/emd_backoffice_internal/delete-citizen-consent-aggregate.xml.tpl", {
        ingress_load_balancer_hostname = local.ingress_load_balancer_https
      })
    }
    emd_backoffice_internal_getMessageByEntityIdAndMessageId = {
      api_name     = "emd_backoffice_internal"
      operation_id = "getMessageByEntityIdAndMessageId"
      xml_content = templatefile("./api/emd_backoffice_internal/get-message-by-entityId-and-messageId.xml.tpl", {
        ingress_load_balancer_hostname = local.ingress_load_balancer_https
      })
    }
    emd_backoffice_internal_deleteMessageByEntityIdAndMessageId = {
      api_name     = "emd_backoffice_internal"
      operation_id = "deleteMessageByEntityIdAndMessageId"
      xml_content = templatefile("./api/emd_backoffice_internal/delete-message-by-entityId-and-messageId.xml.tpl", {
        ingress_load_balancer_hostname = local.ingress_load_balancer_https
      })
    }
    emd_backoffice_internal_getUsers = {
      api_name     = "emd_backoffice_internal"
      operation_id = "getUsers"
      xml_content = templatefile("./api/emd_backoffice_internal/get-user.xml.tpl", {
        ingress_load_balancer_hostname = local.ingress_load_balancer_https
      })
    }
    emd_backoffice_internal_getAvailableRoles = {
      api_name     = "emd_backoffice_internal"
      operation_id = "getAvailableRoles"
      xml_content = templatefile("./api/emd_backoffice_internal/get-user-roles.xml.tpl", {
        ingress_load_balancer_hostname = local.ingress_load_balancer_https
      })
    }
    emd_backoffice_internal_replaceUserRoles = {
      api_name     = "emd_backoffice_internal"
      operation_id = "replaceUserRoles"
      xml_content = templatefile("./api/emd_backoffice_internal/post-replace-roles.xml.tpl", {
        ingress_load_balancer_hostname = local.ingress_load_balancer_https
      })
    }
    emd_backoffice_internal_patchTpp = {
      api_name     = "emd_backoffice_internal"
      operation_id = "patchTpp"
      xml_content = templatefile("./api/emd_backoffice_internal/patch-tpp.xml.tpl", {
        ingress_load_balancer_hostname = local.ingress_load_balancer_https
      })
    }
    emd_backoffice_internal_retrievalTokens = {
      api_name     = "emd_backoffice_internal"
      operation_id = "retrievalTokens"
      xml_content = templatefile("./api/emd_backoffice_internal/post-save-retrieval-payload.xml.tpl", {
        ingress_load_balancer_hostname = local.ingress_load_balancer_https
        # Environments where the operation is enabled; elsewhere it answers 404.
        enabled = contains(["dev", "uat"], var.env)
      })
    }
    emd_backoffice_internal_saveTpp = {
      api_name     = "emd_backoffice_internal"
      operation_id = "saveTpp"
      xml_content = templatefile("./api/emd_backoffice_internal/post-save-tpp.xml.tpl", {
        ingress_load_balancer_hostname = local.ingress_load_balancer_https
        # Environments where the operation is enabled, elsewhere it answers 404.
        enabled = contains(["dev", "uat"], var.env)
      })
    }
    emd_backoffice_internal_deleteTpp = {
      api_name     = "emd_backoffice_internal"
      operation_id = "deleteTpp"
      xml_content = templatefile("./api/emd_backoffice_internal/delete-tpp.xml.tpl", {
        ingress_load_balancer_hostname = local.ingress_load_balancer_https
        # Environments where the operation is enabled; elsewhere it answers 404.
        enabled = contains(["dev", "uat"], var.env)
      })
    }
    emd_backoffice_internal_getTppCredentials = {
      api_name     = "emd_backoffice_internal"
      operation_id = "getTppCredentials"
      xml_content = templatefile("./api/emd_backoffice_internal/get-tpp-credentials.xml.tpl", {
        ingress_load_balancer_hostname = local.ingress_load_balancer_https
        # Environments where the operation is enabled; elsewhere it answers 404.
        enabled = contains(["dev", "uat"], var.env)
      })
    }
    emd_backoffice_internal_updateTppCredentials = {
      api_name     = "emd_backoffice_internal"
      operation_id = "updateTppCredentials"
      xml_content = templatefile("./api/emd_backoffice_internal/put-tpp-credentials.xml.tpl", {
        ingress_load_balancer_hostname = local.ingress_load_balancer_https
        # Environments where the operation is enabled; elsewhere it answers 404.
        enabled = contains(["dev", "uat"], var.env)
      })
    }
    emd_backoffice_internal_saveCitizenConsent = {
      api_name     = "emd_backoffice_internal"
      operation_id = "saveCitizenConsent"
      xml_content = templatefile("./api/emd_backoffice_internal/post-save-citizen-consent.xml.tpl", {
        ingress_load_balancer_hostname = local.ingress_load_balancer_https
        # Operation enabled only in dev and uat: elsewhere the policy answers 404.
        enabled = contains(["dev", "uat"], var.env)
      })
    }
    emd_backoffice_internal_getTppPagopaCredentials = {
      api_name     = "emd_backoffice_internal"
      operation_id = "getTppPagopaCredentials"
      xml_content = templatefile("./api/emd_backoffice_internal/get-tpp-pagopa-credentials.xml.tpl", {
        ingress_load_balancer_hostname = local.ingress_load_balancer_https
        # Environments where the operation is enabled; elsewhere it answers 404.
        enabled = contains(["dev", "uat"], var.env)
      })
    }
    emd_backoffice_internal_createTppPagopaCredentials = {
      api_name     = "emd_backoffice_internal"
      operation_id = "createTppPagopaCredentials"
      xml_content = templatefile("./api/emd_backoffice_internal/post-tpp-pagopa-credentials.xml.tpl", {
        ingress_load_balancer_hostname = local.ingress_load_balancer_https
        # Environments where the operation is enabled; elsewhere it answers 404.
        enabled = contains(["dev", "uat"], var.env)
      })
    }
    emd_backoffice_internal_deleteTppPagopaCredentials = {
      api_name     = "emd_backoffice_internal"
      operation_id = "deleteTppPagopaCredentials"
      xml_content = templatefile("./api/emd_backoffice_internal/delete-tpp-pagopa-credentials.xml.tpl", {
        ingress_load_balancer_hostname = local.ingress_load_balancer_https
        # Environments where the operation is enabled; elsewhere it answers 404.
        enabled = contains(["dev", "uat"], var.env)
      })
    }
    emd_backoffice_internal_sendMessage = {
      api_name     = "emd_backoffice_internal"
      operation_id = "sendMessage"
      xml_content = templatefile("./api/emd_backoffice_internal/post-send-courtesy-message.xml.tpl", {
        ingress_load_balancer_hostname = local.ingress_load_balancer_https
        # Environments where the operation is enabled; elsewhere it answers 404.
        enabled = contains(["dev", "uat"], var.env)
      })
    }
    emd_backoffice_internal_getTppOnSelfcare = {
      api_name     = "emd_backoffice_internal"
      operation_id = "getTppOnSelfcare"
      xml_content = templatefile("./api/emd_backoffice_internal/get-tpp-on-selfcare.xml.tpl", {
        ingress_load_balancer_hostname = local.ingress_load_balancer_https
      })
    }
  }
}

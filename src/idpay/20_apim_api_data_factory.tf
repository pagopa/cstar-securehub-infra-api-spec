# #
# # IDPAY PRODUCT for internal use from data factory
# #
#
module "idpay_data_factory_product" {
  source = "./.terraform/modules/__v4__/api_management_product"

  product_id   = "idpay-itn-data-factory"
  display_name = "IDPAY ITN Data Factory"
  description  = "IDPAY ITN Data Factory"

  api_management_name = data.azurerm_api_management.apim_core.name
  resource_group_name = data.azurerm_resource_group.apim_rg.name

  published             = false
  subscription_required = true
  approval_required     = false
}

# #
# # IDPAY API for internal use from data factory
# #
#

resource "azurerm_api_management_api" "idpay_data_factory" {
  name                = "${var.env_short}-idpay-itn-data-factory"
  api_management_name = data.azurerm_api_management.apim_core.name
  resource_group_name = data.azurerm_resource_group.apim_rg.name

  revision              = "1"
  display_name          = "IDPAY ITN Data Factory"
  path                  = "idpay-itn/df"
  subscription_required = true
  #service_url           = ""
  protocols = ["https"]

}

resource "azurerm_api_management_api_operation" "idpay_df_report_patch" {
  operation_id        = "idpay-df-report-patch"
  api_name            = azurerm_api_management_api.idpay_data_factory.name
  api_management_name = data.azurerm_api_management.apim_core.name
  resource_group_name = data.azurerm_resource_group.apim_rg.name
  display_name        = "IDPAY DF Report Patch"
  method              = "PATCH"

  url_template = "/initiatives/{initiativeId}/reports/{reportId}"
  template_parameter {
    name     = "initiativeId"
    type     = "string"
    required = true
  }
  template_parameter {
    name     = "reportId"
    type     = "string"
    required = true
  }
  description = "Endpoint for DF in order to perform a report patch for update the status"
}

resource "azurerm_api_management_api_operation_policy" "idpay_df_report_patch_policy" {
  api_name            = azurerm_api_management_api_operation.idpay_df_report_patch.api_name
  api_management_name = azurerm_api_management_api_operation.idpay_df_report_patch.api_management_name
  resource_group_name = azurerm_api_management_api_operation.idpay_df_report_patch.resource_group_name
  operation_id        = azurerm_api_management_api_operation.idpay_df_report_patch.operation_id

  xml_content = templatefile("./apim/api/idpay_data_factory/patch-report-policy.xml.tpl", {
    ingress_load_balancer_hostname = local.domain_aks_ingress_hostname
  })
}

resource "azurerm_api_management_api_operation" "idpay_df_import_producers" {
  operation_id        = "idpay-df-import-producers"
  api_name            = azurerm_api_management_api.idpay_data_factory.name
  api_management_name = data.azurerm_api_management.apim_core.name
  resource_group_name = data.azurerm_resource_group.apim_rg.name
  display_name        = "IDPAY DF Import Producers"
  method              = "POST"
  url_template        = "/producers"
  description         = "Endpoint for DF in order to import producers"
}

resource "azurerm_api_management_api_operation_policy" "idpay_df_import_producers_policy" {
  api_name            = azurerm_api_management_api_operation.idpay_df_import_producers.api_name
  api_management_name = azurerm_api_management_api_operation.idpay_df_import_producers.api_management_name
  resource_group_name = azurerm_api_management_api_operation.idpay_df_import_producers.resource_group_name
  operation_id        = azurerm_api_management_api_operation.idpay_df_import_producers.operation_id

  xml_content = templatefile("./apim/api/idpay_data_factory/post-import-producers-policy.xml.tpl", {
    ingress_load_balancer_hostname = local.domain_aks_ingress_hostname
  })
}

resource "azurerm_api_management_api_operation" "idpay_df_put_tokens" {
  operation_id        = "idpay-df-put-tokens"
  api_name            = azurerm_api_management_api.idpay_data_factory.name
  api_management_name = data.azurerm_api_management.apim_core.name
  resource_group_name = data.azurerm_resource_group.apim_rg.name
  display_name        = "IDPAY DF Tokenize Fiscal Code"
  method              = "PUT"
  url_template        = "/tokens"
  description         = "Endpoint for DF in order to tokenize a fiscal code via mcshared-datavault (onboarding census pipeline)"
}

resource "azurerm_api_management_api_operation_policy" "idpay_df_put_tokens_policy" {
  api_name            = azurerm_api_management_api_operation.idpay_df_put_tokens.api_name
  api_management_name = azurerm_api_management_api_operation.idpay_df_put_tokens.api_management_name
  resource_group_name = azurerm_api_management_api_operation.idpay_df_put_tokens.resource_group_name
  operation_id        = azurerm_api_management_api_operation.idpay_df_put_tokens.operation_id

  xml_content = templatefile("./apim/api/idpay_data_factory/put-tokens-policy.xml.tpl", {
    mcshared_datavault_url = local.mcshared-datavault-url
  })
}

resource "azurerm_api_management_api_operation" "idpay_df_refund_exports_prepare" {
  operation_id        = "idpay-df-refund-exports-prepare"
  api_name            = azurerm_api_management_api.idpay_data_factory.name
  api_management_name = data.azurerm_api_management.apim_core.name
  resource_group_name = data.azurerm_resource_group.apim_rg.name
  display_name        = "IDPAY DF Refund Exports Prepare"
  method              = "POST"

  url_template = "/internal/initiatives/{initiativeId}/refund-exports/prepare"
  template_parameter {
    name     = "initiativeId"
    type     = "string"
    required = true
  }
  description = "Endpoint for DF in order to prepare and chunk APPROVED reward batches for IGRUE E56 export"
}

resource "azurerm_api_management_api_operation_policy" "idpay_df_refund_exports_prepare_policy" {
  api_name            = azurerm_api_management_api_operation.idpay_df_refund_exports_prepare.api_name
  api_management_name = azurerm_api_management_api_operation.idpay_df_refund_exports_prepare.api_management_name
  resource_group_name = azurerm_api_management_api_operation.idpay_df_refund_exports_prepare.resource_group_name
  operation_id        = azurerm_api_management_api_operation.idpay_df_refund_exports_prepare.operation_id

  xml_content = templatefile("./apim/api/idpay_data_factory/post-refund-exports-prepare-policy.xml.tpl", {
    ingress_load_balancer_hostname = local.domain_aks_ingress_hostname
  })
}

resource "azurerm_api_management_api_operation" "idpay_df_refund_exports_complete" {
  operation_id        = "idpay-df-refund-exports-complete"
  api_name            = azurerm_api_management_api.idpay_data_factory.name
  api_management_name = data.azurerm_api_management.apim_core.name
  resource_group_name = data.azurerm_resource_group.apim_rg.name
  display_name        = "IDPAY DF Refund Exports Complete"
  method              = "POST"

  url_template = "/internal/initiatives/{initiativeId}/refund-exports/complete"
  template_parameter {
    name     = "initiativeId"
    type     = "string"
    required = true
  }
  description = "Endpoint for DF in order to persist refund export metadata and transition batches to PENDING_REFUND"
}

resource "azurerm_api_management_api_operation_policy" "idpay_df_refund_exports_complete_policy" {
  api_name            = azurerm_api_management_api_operation.idpay_df_refund_exports_complete.api_name
  api_management_name = azurerm_api_management_api_operation.idpay_df_refund_exports_complete.api_management_name
  resource_group_name = azurerm_api_management_api_operation.idpay_df_refund_exports_complete.resource_group_name
  operation_id        = azurerm_api_management_api_operation.idpay_df_refund_exports_complete.operation_id

  xml_content = templatefile("./apim/api/idpay_data_factory/post-refund-exports-complete-policy.xml.tpl", {
    ingress_load_balancer_hostname = local.domain_aks_ingress_hostname
  })
}

resource "azurerm_api_management_product_api" "idpay_df_product_api" {
  api_management_name = data.azurerm_api_management.apim_core.name
  resource_group_name = data.azurerm_resource_group.apim_rg.name

  product_id = module.idpay_data_factory_product.product_id
  api_name   = azurerm_api_management_api.idpay_data_factory.name

  depends_on = [
    module.idpay_data_factory_product,
    azurerm_api_management_api.idpay_data_factory
  ]
}

resource "azurerm_api_management_subscription" "idpay_df_sub" {
  api_management_name = data.azurerm_api_management.apim_core.name
  resource_group_name = data.azurerm_resource_group.apim_rg.name

  display_name = "${var.env_short}-idpay-df-sub"
  state        = "active"
  product_id   = module.idpay_data_factory_product.id
  depends_on   = [module.idpay_data_factory_product, azurerm_api_management_product_api.idpay_df_product_api]
}

resource "azurerm_key_vault_secret" "idpay_df_subscription_key" {
  name         = "idpay-df-subscription-key"
  value        = azurerm_api_management_subscription.idpay_df_sub.primary_key
  key_vault_id = data.azurerm_key_vault.key_vault_domain.id

  depends_on = [azurerm_api_management_subscription.idpay_df_sub]
}

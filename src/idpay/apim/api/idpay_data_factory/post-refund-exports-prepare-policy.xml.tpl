<policies>
    <inbound>
        <base />
        <set-backend-service base-url="https://${ingress_load_balancer_hostname}/idpaytransactions" />
        <rewrite-uri template="/idpay/merchant/portal/internal/initiatives/{initiativeId}/refund-exports/prepare" />
    </inbound>
    <backend>
        <base />
    </backend>
    <outbound>
        <base />
    </outbound>
    <on-error>
        <base />
    </on-error>
</policies>



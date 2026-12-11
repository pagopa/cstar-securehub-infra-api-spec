# Listmonk public subscription rollout

The `mcshared` listener on Application Gateway routes `/listmonk/*` to APIM
in DEV, UAT and PROD. APIM matches the method and path against the explicit OpenAPI
operations under `/subscription/`, the five assets used by their pages, and
`GET /campaign/{campUUID}/{subUUID}` for the campaign email's browser view.
The policy checks both UUIDs for the campaign view before forwarding the
request to the private ingress.

| Environment | Public URL |
| --- | --- |
| DEV | `https://api-mcshared.dev.cstar.pagopa.it/listmonk` |
| UAT | `https://api-mcshared.uat.cstar.pagopa.it/listmonk` |
| PROD | `https://api-mcshared.cstar.pagopa.it/listmonk` |

## Configure each environment

1. Verify the Listmonk image deployed in AKS and confirm that APIM can resolve and
   reach the private ingress using its DNS name and a valid TLS certificate.
2. Verify that the `mcshared` listener in `cstar-infrastructure/src/core`
   routes `/listmonk/*` to APIM in the target environment.
3. Check the feature settings from the private Listmonk console. The public form
   requires `app.enable_public_subscription_page` and an active public list.
   Export and erasure require `privacy.allow_export` and `privacy.allow_wipe`,
   respectively. Listmonk also controls the preferences and blocklist options
   on the unsubscribe page through its privacy settings.
4. Deploy the APIM API from `cstar-securehub-infra-api-spec/src/mcshared`.
   In the private Listmonk console, set **Settings → General → Root URL** to
   the environment's public URL after the route is available. Apply the
   settings and confirm the private admin page still works.

Listmonk also uses the root URL for tracking and archives. Review the
instance and its campaign templates before switching it.
Keep the default logo and favicon, or configure URLs reachable from Internet.
The ALTCHA configuration requires two routes outside this contract,
`/api/public/captcha/altcha` and `/public/static/altcha.umd.js`.

## Verify the release

- Open `/listmonk/subscription/form` without VPN and submit it for a public
  test list. Verify that Listmonk records the test subscription.
- Add a test subscriber to a private double opt-in list and open the email
  confirmation link without VPN. Verify that the link keeps its list query
  parameters and that the subscription becomes `confirmed` after completing
  Listmonk's opt-in flow. If the instance displays a form, verify its POST and
  the page assets.
- Send a campaign to a confirmed test subscriber on a dedicated test list. Open
  the unsubscribe link from the delivered email on a connection without VPN.
  Verify that the link uses the environment's host and prefix, its assets load,
  and the subscription is still confirmed after opening the page.
- Open the campaign's browser link (`MessageURL`) from a test email without VPN.
  Check that it displays the personalized campaign HTML.
- Submit the form and confirm the test list's subscription status is
  `unsubscribed` in the private console. If List-Unsubscribe headers are enabled,
  also check the mail client's one-click flow with a separate test subscriber.
- If export or erasure is enabled, use disposable test subscribers to verify
  the privacy form submits to the public API prefix. Check receipt of the export
  email and removal of the test subscriber after erasure, respectively.
- Confirm public requests to `/listmonk/admin`, `/listmonk/api/subscribers`,
  unknown subscription routes, tracking and unlisted assets are rejected by
  APIM before reaching the ingress. Include the campaign tracking pixel
  (`/campaign/{campUUID}/{subUUID}/px.png`) and unsupported methods on the
  campaign view. Check malformed UUIDs and GET on POST-only privacy operations.
- Verify that Keycloak on the shared listener still works and that the Listmonk
  console and authenticated API are reachable from the internal network.
- Record status codes, the Listmonk version and test outcomes. Treat full
  opt-in, unsubscribe and campaign view URLs and their subscriber identifiers
  as sensitive.

Review the Terraform plans for `src/mcshared` and `src/core` before deployment.
Validate the imported operations, policy and routing in each target environment.

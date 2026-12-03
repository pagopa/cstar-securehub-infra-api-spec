# Listmonk unsubscribe rollout

The DEV public URL is `https://api-mcshared.dev.cstar.pagopa.it/listmonk`.
The existing `mcshared` listener on Application Gateway routes `/listmonk/*` to
APIM in DEV. APIM matches the method and path against the explicit OpenAPI
operations for unsubscription and its five assets. The API policy requires both
unsubscribe UUIDs before forwarding the request over HTTPS to the private ingress.

## Configure DEV

1. Verify the Listmonk image deployed in AKS and confirm that APIM can resolve and
   reach the private ingress using its DNS name and a valid TLS certificate.
2. Verify that the existing DEV rule for the `mcshared` listener in
   `cstar-infrastructure/src/core` routes `/listmonk/*` to APIM.
3. Use the private Listmonk console to disable `privacy.allow_preferences`,
   `privacy.allow_blocklist`, `privacy.allow_export` and `privacy.allow_wipe`
   for the unsubscribe-only rollout. The v6.2.0 form uses the same POST route for
   list unsubscription, preference changes and global blocklisting. Disabling
   the other capabilities also removes their controls from the form.
4. Deploy the DEV APIM API from `cstar-securehub-infra-api-spec/src/mcshared`.
   In the private Listmonk console, set **Settings → General → Root URL** to
   the DEV public URL after the route is available. Apply the settings and
   confirm the private admin page still works.

Listmonk also uses the root URL for tracking, hosted campaign views, public
signup, opt-in and archives. Review the features used by the target instance
and its campaign templates before switching the root URL. The public contract
covers unsubscription and its assets. If public signup or archives are unused,
disable their General settings to remove their links from the public template.
Keep the default logo and favicon, or configure URLs reachable from Internet.

## Verify the release

- Send a campaign to a confirmed test subscriber on a dedicated test list. Open
  the unsubscribe link from the delivered email on a connection without VPN.
  Verify that the link uses the DEV host and prefix, the page and its assets load,
  and the subscription is still confirmed after opening the page.
- Submit the form and confirm the test list's subscription status is
  `unsubscribed` in the private console. If List-Unsubscribe headers are enabled,
  also check the mail client's one-click flow with a separate test subscriber.
- Confirm public requests to `/listmonk/admin`, `/listmonk/api/subscribers`,
  public signup, opt-in, export, erasure, tracking and unlisted assets are
  rejected by APIM before reaching the ingress. Check a malformed unsubscribe
  UUID and an unlisted HTTP method on a valid route.
- Verify that Keycloak on the shared listener still works and that the Listmonk
  console and authenticated API are reachable from the internal network.
- Record status codes, the Listmonk version and test outcomes. Treat the full
  unsubscribe URL and its subscriber identifier as sensitive.

Run the Terraform review for `src/mcshared` before deployment. Validate the
imported operations and policy in DEV before considering another environment.

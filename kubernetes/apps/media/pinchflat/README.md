# Pinchflat-NGX OIDC

Pinchflat-NGX handles browser login with native OIDC against Kanidm. Its OIDC client cannot use the normal internal DNS path for `sso.franta.us`.

Pinchflat-NGX uses Req/Mint, which resolves IPv4 only (`inet6: false`). Public Cloudflare DNS for `sso.franta.us` is dual-stack, but in-cluster split-horizon DNS returns the direct `envoy-external` LoadBalancer, which is IPv6-only. Discovery then fails with `:nxdomain`, and Assent logs `server is unreachable`.

The workaround:

- Kanidm is attached to `envoy-internal` as well as `envoy-external`, so the same `sso.franta.us` hostname is served on the internal gateway's IPv4 address.
- The Pinchflat pod maps `sso.franta.us` to `10.33.40.13` with a `hostAliases` entry.

Keep these in sync:

- If the `envoy-internal` LoadBalancer IPv4 changes, update the Pinchflat `hostAliases` entry.
- Keep `envoy-internal` attached to Kanidm while that `hostAliases` entry exists.
- Do not attach a gateway OIDC `SecurityPolicy` to `sso.franta.us`; it is the identity provider and would create a login loop.
- Kanidm's `ipFamily: ipv6` only controls its bind address; Kaniop has no dual-stack setting.

Browser traffic still uses the canonical `https://sso.franta.us` issuer, and public access still enters through the Cloudflare tunnel to `envoy-external`. Remove the workaround once Pinchflat-NGX supports IPv6 connections (Mint `inet6: true`) or internal DNS returns an IPv4 address for `sso.franta.us`.

## ID token signing

Kanidm signs ID tokens with `ES256` by default, but this Pinchflat-NGX build expects `RS256` and fails the callback with `expected alg in JWT header to be "RS256", got: "ES256"`. The `pinchflat` Kanidm OAuth2 client sets `jwtLegacyCryptoEnable: true`, which makes Kanidm use legacy `RS256` for this client only. Keep it enabled unless Pinchflat-NGX updates its OIDC client to accept `ES256`.

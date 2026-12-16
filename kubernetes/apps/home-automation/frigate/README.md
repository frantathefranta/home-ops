# Frigate access and streams

| Access | Endpoint | Authentication |
| --- | --- | --- |
| Browser UI | `https://frigate.franta.us` via internal Envoy → `frigate:8971` | Kanidm at Envoy; no native Frigate login |
| In-cluster integrations | `http://frigate.home-automation.svc.cluster.local:5000` | None; trusted cluster clients only |
| Home Assistant | `http://frigate-ha.franta.us:5000`, `frigate-ha.franta.us:8554`, `frigate-ha.franta.us:8555/TCP+UDP` | None; Cilium policy allows only `10.0.20.30/32` and `2600:1702:6630:3fe1:10:0:20:30/128` |
| RTSP restreams | `frigate-streams.franta.us:8554/TCP` | Configure go2rtc RTSP credentials separately |
| WebRTC | `frigate-streams.franta.us:8555/TCP+UDP` | Media transport; not covered by Envoy OIDC |

## Before merging the port cutover

1. In Frigate's existing UI, leave **System → Authentication → Enable authentication** off. Turn off **System → TLS → Enable TLS**, because Envoy terminates HTTPS and will connect to port `8971` over HTTP. In **System → Proxy**, set **Default role** to `admin` if signed-in users should administer Frigate. Envoy gates access to members of the Kanidm `people` group but does not forward per-user Frigate role headers. Save and apply the settings via Frigate; no config is seeded from Git. Direct access to the ClusterIP bypasses Envoy, so keep both HTTP ports cluster-only.
2. Configure go2rtc RTSP credentials before exposing streams if clients on the allowed LAN/VPN cannot all be trusted. Use the Frigate UI configuration editor if needed. Keep the streams LoadBalancer off the public internet.
3. Point the Home Assistant Frigate integration at `http://frigate-ha.franta.us:5000`. Its default live-view URL becomes `rtsp://frigate-ha.franta.us:8554/<stream>`, which the dedicated HA LoadBalancer exposes. Port 5000 is unauthenticated; access is restricted to Home Assistant's addresses by the `ha` Cilium network policy.

## After reconciliation

- Check that the `frigate-oidc` ExternalSecret is ready and the Envoy SecurityPolicy is accepted. In a private browser, confirm the UI requires Kanidm sign-in and a Kanidm `people` user can manage Frigate.
- Confirm `frigate` is a ClusterIP and `frigate-streams` receives an address from Cilium. The latter is published in internal DNS. Set the assigned LoadBalancer IP and port `8555` as a go2rtc WebRTC candidate in Frigate's UI, then test live view or two-way audio. Update the candidate if the allocation changes.
- Confirm `frigate-ha` receives a Cilium LoadBalancer address and `frigate-ha.franta.us` resolves to it. From Home Assistant, check `http://frigate-ha.franta.us:5000/api/version` and the RTSP restream URL; from any other host, confirm those ports are refused by the `ha` network policy.
- Test the direct RTSP restream from an allowed client and verify it requires credentials if configured. The LoadBalancer should expose only the three stream port/protocol pairs above.

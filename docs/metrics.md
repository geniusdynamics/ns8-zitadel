# Metrics

The module can expose Zitadel's Prometheus metrics and let NS8 collect them.
It is off by default.

## Enable

Settings page: **Metrics** -> *Expose Prometheus metrics*.

```bash
api-cli run module/zitadel1/configure-module --data '{
  "host": "zitadel.example.org",
  "http2https": true,
  "lets_encrypt": false,
  "metrics_enabled": true,
  "metrics_drop_instruments": ["rpc.server.request.size", "rpc.server.response.size"]
}'
```

When enabled, `configure-module` sets in `state/zitadel-app.env`:

```
ZITADEL_INSTRUMENTATION_METRIC_EXPORTER_TYPE=prometheus
ZITADEL_INSTRUMENTATION_METRIC_DROPINSTRUMENTS=...
```

## How NS8 reads them

The module ships `imageroot/bin/export-metrics`. The node runs it every five
minutes (`refresh-module-metrics.timer`) and serves the printed text through
`node_exporter`, with a `module="zitadel1"` label added. No scrape target and
no extra port are needed. The command reads
`http://127.0.0.1:${TCP_PORT}/debug/metrics` and prints nothing when metrics
are disabled.

Check it by hand:

```bash
runagent -m zitadel1 export-metrics | head
```

The latest node output is in
`/var/lib/nethserver/node/state/node_exporter/module-zitadel1.prom`.

## Dropping instruments (`DropInstruments`)

Zitadel v4.22.0 added `Instrumentation.Metric.DropInstruments`
([PR #13236](https://github.com/zitadel/zitadel/pull/13236)): a list of
instrument names (wildcards `*` and `?`) that are neither recorded nor
exported. It is useful when the metrics backend bills per ingested sample.

Important semantics from `cmd/defaults.yaml`:

- Zitadel drops `http.server.request.body.size` and
  `http.server.response.body.size` **by default**;
- **a configured list replaces the default**: the module always repeats those
  two names, then adds yours, so setting a list never re-enables them;
- an empty list exports everything, including the defaults.

The module's `metrics_drop_instruments` setting holds only your extra names:
`get-configuration` does not return the two implicit defaults.

A conservative example (redundant size and count histograms, keeping latency):

```json
["rpc.server.request.size", "rpc.server.response.size",
 "rpc.server.requests_per_rpc", "rpc.server.responses_per_rpc"]
```

Dropping `rpc.client.call.duration` or `rpc.server.duration` also removes the
latency data - do it only deliberately.

## Exposure

`/debug/metrics` is served by Zitadel on the same HTTP port as the web
interface and API. While metrics are enabled it is therefore reachable at
`https://<host>/debug/metrics` through Traefik. The NS8 Traefik route has no
path-level middleware, so the module cannot block that path itself: keep the
feature off when metrics must not be reachable, or restrict access in front of
the node. The NS8 collection itself only needs the loopback port.

## Verification

```bash
runagent -m zitadel1 export-metrics | head
runagent -m zitadel1 cat ~/.config/state/zitadel-app.env | grep INSTRUMENTATION_METRIC
api-cli run module/zitadel1/get-configuration | jq '{metrics_enabled, metrics_drop_instruments}'
```

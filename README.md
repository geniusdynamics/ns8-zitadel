# ns8-zitadel

[Zitadel](https://zitadel.com/) is an opensource Identity Infrastructure for organizations, with Multi tenancy Support.

[Docker Compose.](https://raw.githubusercontent.com/zitadel/zitadel/main/docs/docs/self-hosting/deploy/docker-compose.yaml)

This is a template module for [NethServer 8](https://github.com/NethServer/ns8-core).
## Install

Instantiate the module with:

```shell
add-module ghcr.io/geniusdynamics/zitadel:latest 1
```

The output of the command will return the instance name.
Output example:

    {"module_id": "zitadel1", "image_name": "zitadel", "image_url": "ghcr.io/geniusdynamics/zitadel:latest"}

## Configure

Let's assume that the mattermost instance is named `zitadel1`.

Launch `configure-module`, by setting the following parameters:
- `host`: a fully qualified domain name for the application
- `http2https`: enable or disable HTTP to HTTPS redirection (true/false)
- `lets_encrypt`: enable or disable Let's Encrypt certificate (true/false)


Example:

```
api-cli run configure-module --agent module/zitadel1 --data - <<EOF
{
  "host": "zitadel.domain.com",
  "http2https": true,
  "lets_encrypt": false
}
EOF
```

The above command will:
- start and configure the zitadel instance
- configure a virtual host for trafik to access the instance

## Metrics

Prometheus metrics are optional (off by default). Enable them in Settings, or
with `"metrics_enabled": true` in `configure-module`. The module then exposes
Zitadel's `/debug/metrics` and NS8 collects them every five minutes through
`imageroot/bin/export-metrics`:

```bash
runagent -m zitadel1 export-metrics | head
```

`metrics_drop_instruments` lists extra instrument names (wildcards `*` and `?`
allowed) that Zitadel should neither record nor export. The two body-size
histograms Zitadel drops by default always stay dropped (a configured list
replaces the default, so the module repeats them). This uses
`Instrumentation.Metric.DropInstruments`, added in Zitadel v4.22.0. See
[docs/metrics.md](docs/metrics.md) for the semantics and the exposure caveat.

## Get the configuration
You can retrieve the configuration with

```shell
api-cli run get-configuration --agent module/zitadel1
```

## Update Module
You can forcefully update the module

```shell
api-cli run update-module --data '{"module_url":"ghcr.io/geniusdynamics/zitadel:latest","instances":["zitadel1"],"force":true}'
```

## Uninstall

To uninstall the instance:
```shell
remove-module --no-preserve zitadel1
```
    

## Smarthost setting discovery

Some configuration settings, like the smarthost setup, are not part of the
`configure-module` action input: they are discovered by looking at some
Redis keys.  To ensure the module is always up-to-date with the
centralized [smarthost
setup](https://geniusdynamics.github.io/ns8-core/core/smarthost/) every time
zitadel starts, the command `bin/discover-smarthost` runs and refreshes
the `state/smarthost.env` file with fresh values from Redis.

Furthermore if smarthost setup is changed when zitadel is already
running, the event handler `events/smarthost-changed/10reload_services`
restarts the main module service.

See also the `systemd/user/zitadel.service` file.

This setting discovery is just an example to understand how the module is
expected to work: it can be rewritten or discarded completely.

## Debug

some CLI are needed to debug

- The module runs under an agent that initiate a lot of environment variables (in /home/zitadel1/.config/state), it could be nice to verify them
on the root terminal

    `runagent -m zitadel1 env`

- you can become runagent for testing scripts and initiate all environment variables
  
    `runagent -m zitadel1`

 the path become : 
```
    echo $PATH
    /home/zitadel1/.config/bin:/usr/local/agent/pyenv/bin:/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/usr/
```

## Testing

Test the module using the `test-module.sh` script:


    ./test-module.sh <NODE_ADDR> ghcr.io/geniusdynamics/zitadel:latest

The tests are made using [Robot Framework](https://robotframework.org/)

## UI translation

Translated with [Weblate](https://hosted.weblate.org/projects/ns8/).

To setup the translation process:

- add [GitHub Weblate app](https://docs.weblate.org/en/latest/admin/continuous.html#github-setup) to your repository
- add your repository to [hosted.weblate.org]((https://hosted.weblate.org) or ask a NethServer developer to add it to ns8 Weblate project

## Directory login and single sign-on

- [Configure OpenLDAP and Samba AD directory login on Zitadel](docs/ns8-directory-login.md)
- [Configure manual OIDC and track the NS8 provider discovery contract](docs/ns8-sso.md)

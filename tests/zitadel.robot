*** Settings ***
Library    SSHLibrary

*** Variables ***
${HOST}    zitadel.example.org

*** Test Cases ***
Check if zitadel is installed correctly
    ${output}  ${rc} =    Execute Command    add-module ${IMAGE_URL} 1
    ...    return_rc=True
    Should Be Equal As Integers    ${rc}  0
    &{output} =    Evaluate    ${output}
    Set Suite Variable    ${module_id}    ${output.module_id}

Check if zitadel can be configured
    ${rc} =    Execute Command    api-cli run module/${module_id}/configure-module --data '{"host":"${HOST}","http2https":true,"lets_encrypt":false,"metrics_enabled":true,"metrics_drop_instruments":["rpc.server.request.size"]}'
    ...    return_rc=True  return_stdout=False
    Should Be Equal As Integers    ${rc}  0

Check if zitadel works as expected
    ${rc} =    Execute Command    bash -c 'for i in $(seq 1 60); do curl -k -s -o /dev/null -f --resolve ${HOST}:443:127.0.0.1 https://${HOST}/ && exit 0; sleep 5; done; exit 1'
    ...    return_rc=True  return_stdout=False
    Should Be Equal As Integers    ${rc}  0

Check if metrics are exported
    # NS8 runs imageroot/bin/export-metrics every five minutes; with metrics
    # enabled it prints Zitadel's Prometheus exposition from /debug/metrics.
    # return_rc=True returns [stdout, rc]: unpack it before comparing
    ${out}    ${rc} =    Execute Command    bash -c 'for i in $(seq 1 60); do out=$(runagent -m ${module_id} export-metrics); if [ -n "$out" ]; then echo "$out" | head -5; exit 0; fi; sleep 5; done; exit 1'
    ...    return_rc=True
    Should Be Equal As Integers    ${rc}  0    ${out}

Check if the metrics settings are saved
    ${output}    ${rc} =    Execute Command    bash -c 'runagent -m ${module_id} cat zitadel-app.env 2>/dev/null || cat ~/.config/state/zitadel-app.env'
    ...    return_rc=True
    Should Be Equal As Integers    ${rc}  0
    Should Contain    ${output}    ZITADEL_INSTRUMENTATION_METRIC_EXPORTER_TYPE=prometheus
    # the default dropped histograms are repeated, plus the configured one
    Should Contain    ${output}    http.server.request.body.size
    Should Contain    ${output}    rpc.server.request.size

Check if the metrics configuration reads back
    ${output}    ${rc} =    Execute Command    api-cli run module/${module_id}/get-configuration --data '{}'
    ...    return_rc=True
    Should Be Equal As Integers    ${rc}  0    ${output}
    ${config} =    Evaluate    json.loads(r'''${output}''')    modules=json
    Should Be True    ${config}[metrics_enabled]
    Should Contain    ${config}[metrics_drop_instruments]    rpc.server.request.size
    # the implicit defaults are not listed
    Should Not Contain    ${config}[metrics_drop_instruments]    http.server.request.body.size

Check if directory login defaults to disabled
    ${output}    ${rc}=    Execute Command    api-cli run module/${module_id}/get-configuration --data '{}'
    ...    return_rc=True
    Should Be Equal As Integers    ${rc}    0    ${output}
    ${config}=    Evaluate    json.loads($output)    modules=json
    Should Be Empty    ${config}[ldap_domain]
    Should Be Empty    ${config}[ldap_additional_domains]
    Should Be Empty    ${config}[ldap_organizations]
    Should Not Be True    ${config}[ldap_token_configured]

Check if zitadel is removed correctly
    ${rc} =    Execute Command    remove-module --no-preserve ${module_id}
    ...    return_rc=True  return_stdout=False
    Should Be Equal As Integers    ${rc}  0

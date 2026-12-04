source "$ROOT/lib/kubernetes.sh"

crash_loop() {
    web_pods | jq -e 'any(.items[].status.containerStatuses[]?;
      .state.waiting.reason == "CrashLoopBackOff" and .restartCount >= 1)'
}

web_state() {
    local deployment pod
    deployment=$(kube get "deployment/$APP" -o json) || return 1
    jq -e '.status.observedGeneration == .metadata.generation
        and .status.updatedReplicas == 1
        and .status.replicas == 1
        and .status.availableReplicas == 1' <<< "$deployment" >/dev/null || return 1
    pod=$(ready_web_pod) || return 1
    jq -er '[.metadata.uid, .status.podIP, .status.containerStatuses[0].restartCount]
            | map(tostring) | join(" ")' <<< "$pod"
}

phase_setup() {
    kube_web_begin
}

phase_break() {
    web_deployment faulty
    wait_kube crash_loop
}


phase_check() {
    local before after uid address restarts
    before=$(web_state)
    read -r uid address restarts <<< "$before"
    [[ -n $uid && -n $address && $restarts =~ ^[0-9]+$ ]]
    probe_body "http://$address/" "$TOKEN"
    sleep 6
    after=$(web_state)
    [[ $after == "$before" ]]
    probe_body "http://$address/" "$TOKEN"
}

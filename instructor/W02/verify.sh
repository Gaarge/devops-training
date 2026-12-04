#!/usr/bin/env bash

phase_probe() {
    request_host app1.lab.test "$TOKEN-app1"
    request_host app2.lab.test "$TOKEN-app1"
}

phase_repair() {
    host_conf app2 app2.lab.test
    nginx_reload
    ready request_host app2.lab.test "$TOKEN-app2"
}

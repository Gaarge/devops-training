source "$ROOT/lib/container-web.sh"

IMAGE="$PREFIX:site"
VERIFY="$PREFIX:verify"

dockerfile() {
    cat > "$WORK/Dockerfile" <<DOCKERFILE
FROM $NGINX_IMAGE
COPY $1/ /usr/share/nginx/html/
DOCKERFILE
}

deploy_image() {
    build_local "$IMAGE"
    compose_up --force-recreate
    ready http_body "$WEB_URL" "$TOKEN"
}

phase_setup() {
    docker_begin "$PORT" "$AUX_PORT"
    own_image "$IMAGE"
    own_image "$VERIFY"
    mkdir "$WORK/site"
    printf '%s\n' "$TOKEN" > "$WORK/site/index.html"
    cat > "$WORK/.dockerignore" <<'IGNORE'
.lab
.env
compose.yaml
IGNORE
    dockerfile site
    compose_web "$IMAGE" "$PORT"
    deploy_image
}

phase_break() {
    compose rm --stop --force "$WEB"
    docker image rm "$IMAGE"
    dockerfile "site-missing-v$VARIANT"
}


phase_check() {
    local id status=0
    http_body "$WEB_URL" "$TOKEN"
    require_free_port "$AUX_PORT"
    build_local "$VERIFY"
    id=$(docker run --detach --rm --pull=never --name "$PREFIX-verify" --label "devops-lab.project=$PREFIX" \
        --publish "127.0.0.1:$AUX_PORT:80" "$VERIFY")
    ready http_body "http://127.0.0.1:$AUX_PORT/" "$TOKEN" || status=1
    docker stop --time 2 "$id" || status=1
    return "$status"
}

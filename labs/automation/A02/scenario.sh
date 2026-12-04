OLD="v$((1 + VARIANT * 2))"
NEW="v$((2 + VARIANT * 2))"
URL="http://127.0.0.1:$PORT/"

pipeline() {
    bash "$WORK/pipeline.sh" "$@"
}

phase_setup() {
    docker_begin "$PORT"
    own_image "$PREFIX:$OLD"
    own_image "$PREFIX:$NEW"
    mkdir "$WORK/artifacts" "$WORK/.build"
    install -m 0600 "$ROOT/lib/guard.sh" "$META/guard.sh"
    install -m 0755 "$SOURCE/pipeline.sh" "$WORK/pipeline.sh"
    printf 'PREFIX=%s\nPORT=%s\nTOKEN=%s\nOLD=%s\nNEW=%s\nBASE_IMAGE=%s\n' \
        "$PREFIX" "$PORT" "$TOKEN" "$OLD" "$NEW" "$NGINX_IMAGE" > "$META/pipeline.conf"
    printf '%s-@RELEASE@\n' "$TOKEN" > "$WORK/index.template.html"
    cat > "$WORK/Dockerfile" <<DOCKERFILE
FROM $NGINX_IMAGE
COPY .build/index.html /usr/share/nginx/html/index.html
DOCKERFILE
    cat > "$WORK/.dockerignore" <<'IGNORE'
.lab
artifacts
IGNORE
    cat > "$WORK/.gitlab-ci.yml" <<'YAML'
stages: [validate, build, deploy, smoke-test, rollback]
validate:
  stage: validate
  script: ["bash pipeline.sh validate"]
build:
  stage: build
  script: ["bash pipeline.sh build"]
  artifacts:
    paths: ["artifacts/image.env"]
deploy:
  stage: deploy
  script: ["bash pipeline.sh deploy"]
smoke-test:
  stage: smoke-test
  script: ["bash pipeline.sh smoke-test"]
rollback:
  stage: rollback
  when: manual
  script: ["bash pipeline.sh rollback"]
YAML
    printf 'ARTIFACT_KEY=IMAGE_TAG\n' > "$WORK/deploy.env"
    # Prepare the previous release using the same build and deploy stages.
    sed -i "s/^NEW=.*/NEW=$OLD/" "$META/pipeline.conf"
    pipeline build
    pipeline deploy
    ready http_body "$URL" "$TOKEN-$OLD"
    sed -i "s/^NEW=.*/NEW=$NEW/" "$META/pipeline.conf"
    pipeline run
}

phase_break() {
    pipeline rollback
    printf 'ARTIFACT_KEY=VERSION_TAG_V%s\n' "$VARIANT" > "$WORK/deploy.env"
    : > "$META/stages"
    rm -f -- "$META/previous"
}


phase_check() {
    local expected
    expected=$(printf '%s %s\n' validate "$NEW" build "$NEW" deploy "$NEW" smoke-test "$NEW")
    [[ $(<"$META/stages") == "$expected" ]]
    http_body "$URL" "$TOKEN-$NEW"
    [[ $(<"$META/previous") == "$OLD" ]]
    pipeline rollback
    http_body "$URL" "$TOKEN-$OLD"
    pipeline deploy
    pipeline smoke-test
}

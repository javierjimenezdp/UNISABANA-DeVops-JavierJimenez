FROM docker:29-cli AS docker
FROM node:24.18.0-bookworm-slim AS node
FROM jenkins/jenkins:lts-jdk21
USER root
COPY --from=docker /usr/local/bin/docker /usr/local/bin/docker
COPY --from=docker /usr/local/libexec/docker/cli-plugins/docker-buildx /usr/local/libexec/docker/cli-plugins/docker-buildx
COPY --from=node /usr/local/ /usr/local/
RUN apt-get update \
    && apt-get install -y --no-install-recommends curl jq \
    && rm -rf /var/lib/apt/lists/* \
    && curl -fsSL https://kind.sigs.k8s.io/dl/v0.29.0/kind-linux-amd64 -o /usr/local/bin/kind \
    && curl -fsSL https://dl.k8s.io/release/v1.33.1/bin/linux/amd64/kubectl -o /usr/local/bin/kubectl \
    && curl -fsSL https://get.helm.sh/helm-v3.18.6-linux-amd64.tar.gz \
       | tar -xz --strip-components=1 -C /usr/local/bin linux-amd64/helm \
    && chmod 0755 /usr/local/bin/kind /usr/local/bin/kubectl
RUN jenkins-plugin-cli --plugins workflow-aggregator git credentials-binding plain-credentials timestamper
COPY jenkins/configurar.groovy /usr/share/jenkins/ref/init.groovy.d/configurar.groovy

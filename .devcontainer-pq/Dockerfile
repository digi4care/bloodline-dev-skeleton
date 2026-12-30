FROM ghcr.io/jzebedee/blood-devcontainer/image:latest AS openssl-build

USER root

RUN apt-get update \
    && DEBIAN_FRONTEND=noninteractive apt-get install -y --no-install-recommends \
        build-essential \
        ca-certificates \
        curl \
        perl \
    && rm -rf /var/lib/apt/lists/*

WORKDIR /tmp

RUN curl -fsSLo openssl-3.5.10.tar.gz \
        https://github.com/openssl/openssl/releases/download/openssl-3.5.10/openssl-3.5.10.tar.gz \
    && printf '%s  %s\n' \
        '809c73022dfbda5dc7c6c6908cb838d59cbbace61c02f4e6b5cbf0b3c456ca03' \
        'openssl-3.5.10.tar.gz' \
        | sha256sum --check \
    && tar -xzf openssl-3.5.10.tar.gz \
    && cd openssl-3.5.10 \
    && ./Configure no-shared --prefix=/opt/openssl-3.5.10 --openssldir=/opt/openssl-3.5.10/ssl \
    && make -j"$(nproc)" \
    && make install_sw \
    && /opt/openssl-3.5.10/bin/openssl list -signature-algorithms | grep -q 'ML-DSA-65'

FROM ghcr.io/jzebedee/blood-devcontainer/image:latest

USER root
COPY --from=openssl-build /opt/openssl-3.5.10 /opt/openssl-3.5.10
ENV PATH="/opt/openssl-3.5.10/bin:${PATH}"
ENV OPENSSL_CONF="/opt/openssl-3.5.10/ssl/openssl.cnf"

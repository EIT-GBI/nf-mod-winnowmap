ARG DEBIAN_VERSION=13-slim
ARG WINNOWMAP_VERSION=2.03
ARG WINNOWMAP_SHA256=f6375960ee2184b68c0f56d3ca95e12ec3218f9e44aeecbdb14f85f581112c83
ARG SAMTOOLS_VERSION=1.23.1
ARG SAMTOOLS_SHA256=32266198a4bc6a6df395d8526688c9697d9c8e472f888c749fdde2e08ea88dd2
ARG HTSLIB_VERSION=1.23.1
ARG HTSLIB_SHA256=f8a3f36effeec38f043c53ab1f2d9ed45064f14205c5ef8e3c815763b90803c4

# builder #####################################################################

FROM debian:${DEBIAN_VERSION} AS builder

ARG TARGETARCH
ARG WINNOWMAP_VERSION
ARG WINNOWMAP_SHA256
ARG WINNOWMAP_URL="https://github.com/marbl/Winnowmap/archive/v${WINNOWMAP_VERSION}.tar.gz"
ARG SAMTOOLS_VERSION
ARG SAMTOOLS_SHA256
ARG SAMTOOLS_URL="https://github.com/samtools/samtools/releases/download/${SAMTOOLS_VERSION}/samtools-${SAMTOOLS_VERSION}.tar.bz2"
ARG HTSLIB_VERSION
ARG HTSLIB_SHA256
ARG HTSLIB_URL="https://github.com/samtools/htslib/releases/download/${HTSLIB_VERSION}/htslib-${HTSLIB_VERSION}.tar.bz2"

ENV DEBIAN_FRONTEND=noninteractive

RUN apt-get update \
    && apt-get install -y --no-install-recommends \
        build-essential \
        ca-certificates \
        curl \
        libbz2-dev \
        libcurl4-openssl-dev \
        libdeflate-dev \
        liblzma-dev \
        libncurses-dev \
        libssl-dev \
        zlib1g-dev \
    && rm -rf /var/lib/apt/lists/*

WORKDIR /tmp/build

RUN curl -fsSL --retry 3 -o "htslib.tar.bz2" "${HTSLIB_URL}" \
    && echo "${HTSLIB_SHA256}  htslib.tar.bz2" | sha256sum -c - \
    && tar -xjf htslib.tar.bz2 \
    && cd "htslib-${HTSLIB_VERSION}" \
    && ./configure \
        --prefix=/opt/winnowmap \
        --enable-libcurl \
        --enable-s3 \
        --enable-gcs \
    && make -j"$(nproc)" \
    && make install

RUN curl -fsSL --retry 3 -o "samtools.tar.bz2" "${SAMTOOLS_URL}" \
    && echo "${SAMTOOLS_SHA256}  samtools.tar.bz2" | sha256sum -c - \
    && tar -xjf samtools.tar.bz2 \
    && cd "samtools-${SAMTOOLS_VERSION}" \
    && ./configure \
        --prefix=/opt/winnowmap \
        --with-htslib=/opt/winnowmap \
        LDFLAGS="-Wl,-rpath,/opt/winnowmap/lib" \
    && make -j"$(nproc)" all \
    && make install

# Build the aligner. Meryl runs separately when preparing the reference input.
RUN curl -fsSL --retry 3 -o "winnowmap.tar.gz" "${WINNOWMAP_URL}" \
    && echo "${WINNOWMAP_SHA256}  winnowmap.tar.gz" | sha256sum -c - \
    && tar -xzf winnowmap.tar.gz \
    && cd "Winnowmap-${WINNOWMAP_VERSION}" \
    && sed -i '/MAKE.*ext\/meryl/d' Makefile \
    && if [ "${TARGETARCH}" = "arm64" ]; then \
        make -j"$(nproc)" arm_neon=1 aarch64=1 CXX="g++ -fsigned-char"; \
    else \
        make -j"$(nproc)"; \
    fi \
    && install -Dm755 bin/winnowmap /opt/winnowmap/bin/winnowmap

# runtime #####################################################################

FROM debian:${DEBIAN_VERSION} AS runtime

ARG DEBIAN_VERSION
ARG WINNOWMAP_VERSION

LABEL org.opencontainers.image.title="winnowmap" \
    org.opencontainers.image.description="Winnowmap with Samtools on debian:${DEBIAN_VERSION}" \
    org.opencontainers.image.version="${WINNOWMAP_VERSION}" \
    org.opencontainers.image.source="https://github.com/marbl/Winnowmap"

ENV DEBIAN_FRONTEND=noninteractive \
    PATH=/opt/winnowmap/bin:${PATH} \
    LC_ALL=C.UTF-8

RUN apt-get update \
    && apt-get upgrade -y \
    && apt-get install -y --no-install-recommends \
        ca-certificates \
        libbz2-1.0 \
        libcurl4 \
        libdeflate0 \
        libgomp1 \
        liblzma5 \
        libncursesw6 \
        procps \
        libssl3 \
        libstdc++6 \
        zlib1g \
    && apt-get clean \
    && rm -rf /var/lib/apt/lists/* /var/cache/apt/archives/*

COPY --from=builder /opt/winnowmap /opt/winnowmap

# Nextflow invokes the container through Bash.
CMD ["winnowmap", "--help"]

# [Choice] Kali branch: kali-rolling, kali-last-release, kali-bleeding-edge
ARG VARIANT="kali-rolling"
FROM kalilinux/${VARIANT}

LABEL dev.containers.features="common"

ENV LANG=C.UTF-8

# Official Kali container images ship without a metapackage; kali-linux-headless
# is the recommended headless metapackage for containers.
RUN apt-get update \
    && export DEBIAN_FRONTEND=noninteractive \
    && apt-get -y install --no-install-recommends kali-linux-headless \
    && apt-get autoremove -y \
    && apt-get clean -y \
    && rm -rf /var/lib/apt/lists/*

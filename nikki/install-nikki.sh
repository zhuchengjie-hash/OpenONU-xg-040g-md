#!/usr/bin/env bash
#
# install-nikki.sh -- pre-seed the mihomo GeoIP database (Country.mmdb)
# into the OpenONU build tree's files/ overlay.
#
# The luci-app-nikki-concord package itself is now a buildroot package
# (packages/luci-app-nikki-concord) built from the official release apk,
# so the plugin ships apk-registered out of the box (problem 2 of the
# R19 field test, 2026-12-28: a files/-overlay merge left the apk
# database unaware of the plugin). This script keeps only the MMDB
# pre-seeding: the Concord core refuses to start when a profile
# containing GEOIP rules has no MMDB in its working directory
# (-d, i.e. /etc/nikkic/run/core) and falls back to downloading it from
# github.com -- unreachable from a router without a working proxy,
# creating a deadlock: the core needs the proxy to download the file it
# needs to start the proxy. Shipping the file removes the deadlock
# entirely, so a fresh machine only needs a subscription + enable to
# run nikki out of the box.
#
# Source is the MetaCubeX meta-rules-dat release branch via the
# testingcf.jsdelivr.net CDN mirror (reachable from CI and CN networks).
#
# Usage: ./install-nikki.sh /path/to/openonu-tree
#
set -euo pipefail

OPENONU_ROOT="${1:-.}"

# Resolve to an absolute path BEFORE any later cd, so relative paths
# cannot silently break.
OPENONU_ROOT="$(readlink -f "${OPENONU_ROOT}")"

if [ ! -f "${OPENONU_ROOT}/rules.mk" ]; then
    echo "ERROR: ${OPENONU_ROOT} does not look like an OpenWrt/OpenONU build tree (rules.mk not found)" >&2
    exit 1
fi

MMDB_DIR="${OPENONU_ROOT}/files/etc/nikkic/run/core"
MMDB_PATH="${MMDB_DIR}/Country.mmdb"
MMDB_URL="https://testingcf.jsdelivr.net/gh/MetaCubeX/meta-rules-dat@release/country.mmdb"

if [ ! -s "${MMDB_PATH}" ]; then
    echo ">> pre-seeding mihomo GeoIP database (Country.mmdb)"
    mkdir -p "${MMDB_DIR}"
    curl -fSL --retry 5 --retry-delay 3 --connect-timeout 30 \
        -o "${MMDB_PATH}" "${MMDB_URL}"
fi
MMDB_SIZE="$(stat -c '%s' "${MMDB_PATH}")"
if [ "${MMDB_SIZE}" -lt 1000000 ]; then
    echo "ERROR: Country.mmdb looks truncated (${MMDB_SIZE} bytes)" >&2
    exit 1
fi
echo ">> Country.mmdb seeded: ${MMDB_SIZE} bytes"

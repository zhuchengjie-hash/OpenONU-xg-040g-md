#!/usr/bin/env bash
#
# install-nikki.sh -- integrate luci-app-nikki-concord into an OpenONU/OpenWrt
# build tree as a rootfs overlay.
#
# nikki-concord (https://github.com/user-7392/nikki-concord) is a packaging
# project that ships ready-made LuCI packages bundling the Rust Concord core
# and the Zashboard dashboard. It publishes prebuilt ipk/apk assets on its
# GitHub Releases; this script downloads the pinned aarch64_cortex-a53 ipk,
# verifies its SHA256, and merges the payload into the build tree's files/
# overlay so the firmware image contains everything out of the box.
#
# Usage: ./install-nikki.sh /path/to/openonu-tree
#
# Environment overrides:
#   NIKKI_VERSION     release tag   (default: v0.1.0-r52)
#   NIKKI_IPK_SHA256  expected sha256 of the ipk asset
#
set -euo pipefail

NIKKI_VERSION="${NIKKI_VERSION:-v0.1.0-r52}"
NIKKI_IPK_NAME="luci-app-nikki-concord-0.1.0-r52_aarch64_cortex-a53.ipk"
NIKKI_IPK_SHA256="${NIKKI_IPK_SHA256:-3feca92408c093bd77242f0d6e92a30c27649065d139b70f4ca15436aa7876ed}"

OPENONU_ROOT="${1:-.}"

# Resolve to an absolute path BEFORE any cd: the script changes CWD later
# (mktemp extraction dir), so relative paths would silently break.
OPENONU_ROOT="$(readlink -f "${OPENONU_ROOT}")"

if [ ! -f "${OPENONU_ROOT}/rules.mk" ]; then
    echo "ERROR: ${OPENONU_ROOT} does not look like an OpenWrt/OpenONU build tree (rules.mk not found)" >&2
    exit 1
fi

DL_DIR="${OPENONU_ROOT}/dl"
OVERLAY_DIR="${OPENONU_ROOT}/files"
mkdir -p "${DL_DIR}" "${OVERLAY_DIR}"

IPK_PATH="${DL_DIR}/${NIKKI_IPK_NAME}"
DOWNLOAD_URL="https://github.com/user-7392/nikki-concord/releases/download/${NIKKI_VERSION}/${NIKKI_IPK_NAME}"

if [ ! -f "${IPK_PATH}" ]; then
    echo ">> downloading ${DOWNLOAD_URL}"
    curl -fSL --retry 5 --retry-delay 3 --connect-timeout 30 \
        -o "${IPK_PATH}" "${DOWNLOAD_URL}"
fi

echo ">> verifying sha256"
echo "${NIKKI_IPK_SHA256}  ${IPK_PATH}" | sha256sum -c -

TMP_DIR="$(mktemp -d)"
trap 'rm -rf "${TMP_DIR}"' EXIT

# An OpenWrt .ipk is a tar.gz containing control.tar.gz + data.tar.gz
# (+ debian-binary). Older builds used an ar archive. Handle both, and both
# data.tar compression variants (gz / zstd).
cd "${TMP_DIR}"
if tar tzf "${IPK_PATH}" >/dev/null 2>&1; then
    tar xzf "${IPK_PATH}"
else
    ar x "${IPK_PATH}"
fi

DATA_TAR="$(ls data.tar.* 2>/dev/null | head -n1 || true)"
if [ -z "${DATA_TAR}" ]; then
    echo "ERROR: no data.tar.* found inside ${NIKKI_IPK_NAME}" >&2
    exit 1
fi
echo ">> extracting ${DATA_TAR} into ${OVERLAY_DIR}"
case "${DATA_TAR}" in
    *.tar.gz)  tar xzf "${DATA_TAR}" -C "${OVERLAY_DIR}" ;;
    *.tar.zst) zstd -dq "${DATA_TAR}" -o data.tar && tar xf data.tar -C "${OVERLAY_DIR}" ;;
    *)         tar xf "${DATA_TAR}" -C "${OVERLAY_DIR}" ;;
esac

# Sanity check: the package must contain the procd init script and the LuCI
# menu definition, otherwise the overlay would silently miss the app.
for probe in etc/init.d etc/config usr/share/luci/menu.d; do
    if ! [ -d "${OVERLAY_DIR}/${probe}" ]; then
        echo "WARNING: expected directory '${probe}' missing from nikki-concord payload" >&2
    fi
done

# ---------------------------------------------------------------------------
# Pre-seed the mihomo GeoIP database (Country.mmdb).
#
# The Concord core refuses to start when a profile containing GEOIP rules has
# no MMDB in its working directory (-d, i.e. /etc/nikkic/run/core) and falls
# back to downloading it from github.com -- which is unreachable from a
# router without a working proxy, creating a deadlock: the core needs the
# proxy to download the file it needs to start the proxy. On a freshly
# flashed router this manifests as a procd crash-loop the moment nikki is
# enabled with a valid subscription. Shipping the file inside the firmware
# removes the deadlock entirely, so a fresh machine only needs a
# subscription + enable to run nikki out of the box.
# Source is the MetaCubeX meta-rules-dat release branch via the
# testingcf.jsdelivr.net CDN mirror (reachable from CI and CN networks).
MMDB_DIR="${OVERLAY_DIR}/etc/nikkic/run/core"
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

# ---------------------------------------------------------------------------
# Auto-fill the Zashboard backend with the fixed API secret.
#
# The pinned API secret lives in overlay/etc/uci-defaults/99_z-nikkic-admin-secret
# (it overrides the package's first-boot random secret at runtime). The value
# below must stay in sync with it.
#
# Zashboard natively accepts backend parameters via URL query:
#   ?hostname=<host>&port=<port>&secret=<secret>
# The SetupPage pre-fills the form from them (and switches to a matching
# saved backend automatically), so the user never has to copy the secret
# by hand. This snippet makes a plain "/ui/" visit behave that way.
#
# Two situations are covered:
# 1. No saved backend yet -> append the query once (guarded by the absence
#    of "secret" in the current query, so it never loops).
# 2. A saved backend whose password is NOT the pinned secret (e.g. left
#    over from an older firmware with a random first-boot secret) ->
#    rewrite the stored password in localStorage and reload once. The
#    reload is only triggered when a change was actually made, so it is
#    naturally idempotent and never loops.
NIKKIC_API_SECRET="${NIKKIC_API_SECRET:-admin}"
DASH_INDEX="${OVERLAY_DIR}/usr/share/nikkic/dashboard/index.html"
if [ -f "${DASH_INDEX}" ]; then
    if grep -q "nikkic-backend-autofill" "${DASH_INDEX}"; then
        echo ">> zashboard backend autofill already present, skipping"
    else
        python3 - "${DASH_INDEX}" "${NIKKIC_API_SECRET}" <<'PYEOF'
import sys
path, secret = sys.argv[1], sys.argv[2]
with open(path, 'r', encoding='utf-8') as f:
    html = f.read()
snippet = '''    <script id="nikkic-backend-autofill">
      ;(function () {
        var SECRET = '%s';
        var KEY = 'setup/api-list';
        try {
          var list = null;
          try {
            list = JSON.parse(localStorage.getItem(KEY) || 'null');
          } catch (e) {}
          if (Array.isArray(list) && list.length) {
            var changed = false;
            for (var i = 0; i < list.length; i++) {
              var b = list[i];
              if (b && b.password !== SECRET) {
                b.password = SECRET;
                changed = true;
              }
            }
            if (changed) {
              localStorage.setItem(KEY, JSON.stringify(list));
              window.location.reload();
              return;
            }
          } else {
            var q = new URLSearchParams(window.location.search);
            if (!q.has('secret')) {
              q.set('hostname', window.location.hostname);
              q.set('port', window.location.port || (window.location.protocol === 'https:' ? '443' : '80'));
              q.set('secret', SECRET);
              window.location.replace(window.location.pathname + window.location.hash + '?' + q.toString());
            }
          }
        } catch (e) {}
      })();
    </script>''' % secret
marker = '</body>'
assert marker in html, '</body> not found in %s' % path
html = html.replace(marker, snippet + '\n  ' + marker, 1)
with open(path, 'w', encoding='utf-8') as f:
    f.write(html)
PYEOF
        echo ">> zashboard backend autofill injected (secret pinned: ${NIKKIC_API_SECRET})"
    fi
else
    echo "WARNING: ${DASH_INDEX} not found, backend autofill not injected" >&2
fi

echo ">> nikki-concord ${NIKKI_VERSION} merged into ${OVERLAY_DIR}"
find "${OVERLAY_DIR}" -maxdepth 2 -type d | sort | sed 's/^/   /'

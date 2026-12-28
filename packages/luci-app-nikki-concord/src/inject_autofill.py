#!/usr/bin/env python3
"""Inject the Zashboard backend-autofill snippet into index.html.

Makes a plain /ui/ visit pre-fill the backend form (hostname/port/secret)
using the fixed nikkic API secret, so the user never has to copy the
secret by hand after a flash. Zashboard natively accepts backend
parameters via URL query (?hostname=&port=&secret=); its SetupPage
pre-fills from them, this wrapper makes a bare /ui/ behave that way.

Idempotent: skips when the marker is already present. Called by the
luci-app-nikki-concord package install step at build time; the secret
must stay in sync with overlay/etc/uci-defaults/99_z-nikkic-admin-secret.
"""
import sys

MARKER_ID = "nikkic-backend-autofill"

SNIPPET = '''    <script id="%(id)s">
      ;(function () {
        var SECRET = '%(secret)s';
        try {
          var q = new URLSearchParams(window.location.search);
          var hasBackends = false;
          try {
            hasBackends = (JSON.parse(localStorage.getItem('setup/api-list') || '[]').length > 0);
          } catch (e) {}
          if (!q.has('secret') && !hasBackends) {
            q.set('hostname', window.location.hostname);
            q.set('port', window.location.port || (window.location.protocol === 'https:' ? '443' : '80'));
            q.set('secret', SECRET);
            window.location.replace(window.location.pathname + window.location.hash + '?' + q.toString());
          }
        } catch (e) {}
      })();
    </script>'''


def main() -> int:
    if len(sys.argv) != 3:
        print("usage: inject_autofill.py <index.html path> <secret>", file=sys.stderr)
        return 2
    path, secret = sys.argv[1], sys.argv[2]
    with open(path, "r", encoding="utf-8") as f:
        html = f.read()
    if MARKER_ID in html:
        print(">> zashboard backend autofill already present, skipping")
        return 0
    if "</body>" not in html:
        print(f"ERROR: </body> not found in {path}", file=sys.stderr)
        return 1
    snippet = SNIPPET % {"id": MARKER_ID, "secret": secret}
    html = html.replace("</body>", snippet + "\n  </body>", 1)
    with open(path, "w", encoding="utf-8") as f:
        f.write(html)
    print(f">> zashboard backend autofill injected (secret pinned: {secret})")
    return 0


if __name__ == "__main__":
    sys.exit(main())

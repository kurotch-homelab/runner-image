#!/bin/bash
set -euo pipefail
prefs='/Library/Managed Preferences/com.cloudflare.warp.plist'
cli='/Applications/Cloudflare WARP.app/Contents/Resources/warp-cli'
case "$1" in
  connect)
    [[ ! -e "$prefs" ]] || { echo 'An existing WARP configuration is present' >&2; exit 1; }
    version=2026.9.3927.0
    pkg="$RUNNER_TEMP/cloudflare-one.pkg"
    curl --fail --silent --show-error --location --retry 3 --max-time 180 \
      "https://downloads.cloudflareclient.com/v1/download/macos/version/$version" -o "$pkg"
    echo "6e5a3b00be447d5cf64c44ca967fcc522638e07405f38d86814c39eb0056e02d  $pkg" | shasum -a 256 -c -
    pkgutil --check-signature "$pkg" | grep -F 'Developer ID Installer: Cloudflare Inc. (68WVV388M8)' >/dev/null
    sudo -n installer -pkg "$pkg" -target /
    "$cli" --version
    echo 'mesh_started=true' >> "$GITHUB_STATE"
    : "${MESH_CLIENT_ID:?missing release Mesh client ID}" "${MESH_CLIENT_SECRET:?missing release Mesh client secret}"
    # Send the plist through stdin. The secret is never an argument to sudo or written to the checkout.
    sudo -n mkdir -p '/Library/Managed Preferences'
    python3 - <<'PY' | sudo -n sh -c 'umask 077; cat > "$1"' sh "$prefs"
import os, plistlib, sys
plistlib.dump({"organization": os.environ["MESH_ORGANIZATION"], "auth_client_id": os.environ["MESH_CLIENT_ID"],
               "auth_client_secret": os.environ["MESH_CLIENT_SECRET"], "auto_connect": 1,
               "onboarding": False, "service_mode": "warp"}, sys.stdout.buffer)
PY
    "$cli" --accept-tos mdm refresh
    "$cli" --accept-tos connect
    for ((i=0; i<45; i++)); do
      if "$cli" --accept-tos status | grep -Fxq 'Status update: Connected'; then
        [[ "$("$cli" --accept-tos registration organization)" == "$MESH_ORGANIZATION" ]]
        networks=$("$cli" --accept-tos vnet)
        grep -Fxq "Currently selected: $MESH_VNET" <<<"$networks"
        [[ "$(grep -Ec '^[[:space:]]*ID: ' <<<"$networks")" == 1 ]]
        exit 0
      fi
      sleep 2
    done
    "$cli" --accept-tos status
    exit 1
    ;;
  disconnect)
    sudo -n rm -f "$prefs"
    "$cli" --accept-tos mdm refresh
    "$cli" --accept-tos disconnect
    # Refreshing the managed configuration can already remove the registration.
    if ! result=$("$cli" --accept-tos registration delete 2>&1); then
      case "$result" in
        *'Missing registration.'*) ;;
        *) echo "$result" >&2; exit 1 ;;
      esac
    fi
    ;;
esac

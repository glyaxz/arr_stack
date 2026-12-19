#!/usr/bin/with-contenv bash
set -e

config=/config/qBittorrent/qBittorrent.conf
config_dir=${config%/*}
mkdir -p "$config_dir"

if [ ! -f "$config" ]; then
    printf '[WebUI]\nHostHeaderValidation=false\n' > "$config"
    chown "${PUID}:${PGID}" "$config_dir" "$config"
    exit 0
fi

tmp=$(mktemp "${config}.XXXXXX")
awk '
BEGIN { in_preferences = 0; in_webui = 0; found_webui = 0; found_setting = 0 }
/^\[/ {
    if (in_webui && !found_setting) {
        print "HostHeaderValidation=false"
        found_setting = 1
    }
    in_preferences = ($0 == "[Preferences]")
    in_webui = ($0 == "[WebUI]")
    if (in_webui) found_webui = 1
}
in_preferences && /^WebUI\\HostHeaderValidation=/ { next }
in_webui && /^HostHeaderValidation=/ {
    if (!found_setting) print "HostHeaderValidation=false"
    found_setting = 1
    next
}
{ print }
END {
    if (in_webui && !found_setting)
        print "HostHeaderValidation=false"
    if (!found_webui)
        print "\n[WebUI]\nHostHeaderValidation=false"
}
' "$config" > "$tmp"

chown --reference="$config" "$tmp"
chmod --reference="$config" "$tmp"
mv "$tmp" "$config"

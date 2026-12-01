#!/usr/bin/env bash
set -Eeuo pipefail
umask 077
export DONOR_MOBILE_DIR="$(cd "$(dirname "$0")" && pwd -P)"
website_root="${1:-.}"
if [[ "$website_root" == --cari ]]; then
    docker info >/dev/null 2>&1 || { echo "Buka Docker Desktop dan aktifkan integrasi untuk distro WSL website." >&2; exit 1; }
    roots=()
    while IFS= read -r id; do
        [[ -n "$id" ]] || continue
        candidate="$(docker inspect --format '{{index .Config.Labels "com.docker.compose.project.working_dir"}}' "$id")"
        [[ -f "$candidate/docker-compose.yml" && -f "$candidate/src/app/Filament/Admin/Resources/PendaftaranDonorResource.php" && -f "$candidate/src/app/Services/LayananPermintaanDarah.php" ]] || continue
        seen=false
        for existing in "${roots[@]}"; do [[ "$existing" == "$candidate" ]] && seen=true; done
        if [[ "$seen" == false ]]; then roots+=("$candidate"); fi
    done < <(docker ps --filter 'label=com.docker.compose.service=php' --format '{{.ID}}')
    if (( ${#roots[@]} == 1 )); then
        website_root="${roots[0]}"
        printf 'Website Donor Darah ditemukan di %s\n' "$website_root"
    else
        printf 'Jalankan website dulu. Masukkan folder WSL yang memuat docker-compose.yml dan src/artisan.\n' >&2
        if (( ${#roots[@]} )); then printf '  %s\n' "${roots[@]}" >&2; fi
        read -r -p "Folder website: " website_root
        [[ -n "$website_root" ]] || exit 1
    fi
fi
web="$(cd "$website_root" && pwd -P)"
cd "$web"
[[ -f docker-compose.yml && -f src/artisan ]] || { echo "Jalankan dari folder website yang berisi docker-compose.yml dan src/artisan." >&2; exit 1; }
site=(docker compose -f "$web/docker-compose.yml")
php_id="$("${site[@]}" ps -q php)"
[[ -n "$php_id" ]] || { echo "Nyalakan website dengan docker compose up -d." >&2; exit 1; }
export DONOR_PHP_IMAGE="$(docker inspect --format '{{.Config.Image}}' "$php_id")"
state="${XDG_CONFIG_HOME:-$HOME/.config}/donordarah/$(printf '%s' "$web" | sha256sum | cut -c1-16)"
mkdir -p "$state"; chmod 700 "$state"; exec 9>"$state/setup.lock"; flock -x 9
patchfile="$DONOR_MOBILE_DIR/integrasi/lampiran-filament.patch"
if git apply --reverse --check "$patchfile" 2>/dev/null; then
    install_patch=0
elif git apply --check "$patchfile"; then
    install_patch=1
else
    echo "File Filament berbeda dari versi paket. Periksa $patchfile." >&2; exit 1
fi
export DONOR_ENV_FILE="$state/api.env" DONOR_MAIL_ENV="$state/mail.env"
tmp_cfg="$(mktemp "$state/api.XXXXXX")"; tmp_keys="$(mktemp "$state/keys.XXXXXX")"
trap 'rm -f "$tmp_cfg" "$tmp_keys"' EXIT
"${site[@]}" exec -T php php < "$DONOR_MOBILE_DIR/integrasi/konfigurasi.php" > "$tmp_cfg"
if [[ ! -f "$state/keys.env" ]]; then
    python3 -c 'import secrets,base64;print("JWT_SECRET="+secrets.token_urlsafe(48));print("MOBILE_MAIL_KEY="+base64.b64encode(secrets.token_bytes(32)).decode())' > "$tmp_keys"
    mv "$tmp_keys" "$state/keys.env"
fi
google_default="$(sed -n 's/^WEBSITE_GOOGLE_WEB_CLIENT_ID=//p' "$tmp_cfg")"
google_id="${GOOGLE_WEB_CLIENT_ID:-}"
persist_google=true
if [[ -z "$google_id" && -f "$DONOR_MOBILE_DIR/google-client-id.txt" ]]; then
    google_id="$(tr -d '\r' < "$DONOR_MOBILE_DIR/google-client-id.txt")"
elif [[ -z "$google_id" && -f "$state/google-client-id.txt" ]]; then
    google_id="$(cat "$state/google-client-id.txt")"
elif [[ -z "$google_id" ]]; then
    google_id="$google_default"
    persist_google=false
fi
if [[ -n "$google_id" && ! "$google_id" =~ ^[A-Za-z0-9_-]+\.apps\.googleusercontent\.com$ ]]; then
    echo "Periksa Web client ID pada google-client-id.txt." >&2; exit 1
fi
if [[ "$persist_google" == true ]]; then printf '%s\n' "$google_id" > "$state/google-client-id.txt"; fi
printf 'GOOGLE_WEB_CLIENT_ID=%s\n' "$google_id" >> "$tmp_cfg"
cat "$state/keys.env" >> "$tmp_cfg"; grep '^MOBILE_MAIL_KEY=' "$state/keys.env" > "$DONOR_MAIL_ENV"; mv "$tmp_cfg" "$DONOR_ENV_FILE"
mobile=(docker compose -f "$web/docker-compose.yml" -f "$DONOR_MOBILE_DIR/compose.mobile.yml")
"${mobile[@]}" config --quiet
"${mobile[@]}" up -d --build --no-deps mobile-api
ready() { curl -fsS --max-time 5 http://127.0.0.1:18080/ready | python3 -c 'import json,sys;sys.exit(json.load(sys.stdin).get("ready") is not True)'; }
for ((i=0;i<60;i++)); do if ready 2>/dev/null; then break; fi; sleep 2; done
ready || { "${mobile[@]}" ps mobile-api; exit 1; }
curl -fsS http://127.0.0.1:18080/health | python3 -c 'import json,sys;sys.exit(json.load(sys.stdin).get("mode")!="website")'
if ((install_patch)); then git apply "$patchfile"; fi
"${site[@]}" exec -T php php artisan route:clear
"${mobile[@]}" up -d --no-deps mobile-mail
"${mobile[@]}" ps mobile-api mobile-mail
echo "FastAPI website aktif di port 18080. Jalankan Coba-HP-Windows.cmd untuk HP USB."

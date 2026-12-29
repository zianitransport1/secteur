#!/usr/bin/env bash
# Prépare le dossier www/ embarqué dans l'app à partir de la page web du dépôt.
# Les bibliothèques (Leaflet, QR code) sont copiées dans l'app pour qu'elle démarre même avec un réseau faible.
set -euo pipefail
cd "$(dirname "$0")/.."
ROOT=..
rm -rf www && mkdir -p www/vendor
cp "$ROOT/index.html" "$ROOT/admin.html" "$ROOT/icon-192.png" "$ROOT/icon-512.png" "$ROOT/manifest.webmanifest" "$ROOT/logo.png" "$ROOT/logo-blanc.png" www/

CDN=https://cdnjs.cloudflare.com/ajax/libs
curl -fsSL "$CDN/leaflet/1.9.4/leaflet.min.css" -o www/vendor/leaflet.min.css
curl -fsSL "$CDN/leaflet/1.9.4/leaflet.min.js"  -o www/vendor/leaflet.min.js
curl -fsSL "$CDN/qrcode-generator/1.4.4/qrcode.min.js" -o www/vendor/qrcode.min.js

# Remplace les liens CDN par les copies locales (sed compatible macOS et Linux)
for f in leaflet/1.9.4/leaflet.min.css leaflet/1.9.4/leaflet.min.js qrcode-generator/1.4.4/qrcode.min.js; do
  sed -i.bak "s#$CDN/$f#vendor/$(basename "$f")#g" www/index.html
done
rm -f www/index.html.bak
# La page admin charge Leaflet à la demande : même remplacement par les copies locales
sed -i.bak "s#$CDN/leaflet/1.9.4/leaflet.min.css#vendor/leaflet.min.css#g; s#$CDN/leaflet/1.9.4/leaflet.min.js#vendor/leaflet.min.js#g" www/admin.html
rm -f www/admin.html.bak
# Admin : l'appli ouvre la page admin EN LIGNE (toujours la dernière version, sans mise à jour de l'appli).
# Copie embarquée gardée seulement pour le mode hors connexion.
mv www/admin.html www/admin-local.html
cat > www/admin.html <<'HTML'
<!DOCTYPE html><html lang="fr"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1"><title>Suivi des tournées</title></head>
<body style="margin:0;background:#0f172a;color:#fff;font-family:system-ui;display:flex;align-items:center;justify-content:center;height:100vh">Chargement…
<script>
  var t = ''; try { t = localStorage.getItem('adm_t') || ''; } catch (e) {}
  var retour = location.origin + '/index.html?sortieAdmin=1';
  if (navigator.onLine === false) location.replace('admin-local.html' + location.hash);
  else location.replace('https://zianitransport1.github.io/secteur/admin.html?app=1&v=' + Date.now() + (t ? '&t=' + encodeURIComponent(t) : '') + '&retour=' + encodeURIComponent(retour) + location.hash);
</script></body></html>
HTML

# Capacitor (registerPlugin) : sans lui, les modules natifs (GPS écran verrouillé) ne sont pas accessibles depuis la page
cp node_modules/@capacitor/core/dist/capacitor.js www/vendor/capacitor.js
grep -q "registerPlugin" www/vendor/capacitor.js || { echo "Erreur : capacitor.js sans registerPlugin" >&2; exit 1; }
sed -i.bak 's#<script src="vendor/leaflet.min.js"></script>#<script src="vendor/capacitor.js"></script><script src="vendor/leaflet.min.js"></script>#' www/index.html
rm -f www/index.html.bak
grep -q 'vendor/capacitor.js' www/index.html || { echo "Erreur : capacitor.js non inséré" >&2; exit 1; }

# Version des écrans (date du commit) et adresse des mises à jour automatiques (la version test a la sienne)
VERSION="$(git show -s --format=%ct HEAD)"
if [ "${GITHUB_REF_NAME:-}" = "v1.5-test" ]; then CANAL=ecrans-test; else CANAL=ecrans; fi
sed -i.bak "s#__VERSION__#$VERSION#g; s#__MAJ_URL__#https://github.com/zianitransport1/secteur/releases/download/$CANAL/#g" www/index.html
rm -f www/index.html.bak
grep -q "+'$VERSION'" www/index.html || { echo "Erreur : version non inscrite" >&2; exit 1; }

if grep -q "cdnjs.cloudflare.com" www/index.html; then
  echo "Erreur : un lien CDN n'a pas été remplacé" >&2; exit 1
fi
echo "www/ prêt"

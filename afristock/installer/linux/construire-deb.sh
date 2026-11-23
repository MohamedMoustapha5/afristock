#!/usr/bin/env bash
# Fabrique le paquet Debian/Ubuntu « AfriStock-<version>-amd64.deb » à partir du build Linux de Flutter.
# Installation chez l'utilisateur : double-clic sur le .deb, ou  sudo apt install ./AfriStock-1.0.0-amd64.deb
#
# Usage : installer/linux/construire-deb.sh <dossier bundle> <dossier de sortie>
#   ex. : installer/linux/construire-deb.sh build/linux/x64/release/bundle dist
#
# Contenu : l'application dans /opt/afristock, la commande « afristock », l'entrée du menu des applications et l'icône.
set -euo pipefail

racine="$(cd "$(dirname "$0")/../.." && pwd)"
bundle="$(realpath "$1")"
mkdir -p "$2"
sortie="$(realpath "$2")"

version="$(grep -oP '^version:\s*\K[0-9]+\.[0-9]+\.[0-9]+' "$racine/pubspec.yaml")"
# Mainteneur affiché par le gestionnaire de paquets : à remplacer par une vraie adresse de contact (variable DEB_MAINTENEUR).
mainteneur="${DEB_MAINTENEUR:-Equipe AfriStock <contact@afristock.invalid>}"

travail="$(mktemp -d)"
trap 'rm -rf "$travail"' EXIT
paquet="$travail/afristock"

install -d "$paquet/DEBIAN" "$paquet/opt/afristock" "$paquet/usr/bin" "$paquet/usr/share/applications"
cp -a "$bundle/." "$paquet/opt/afristock/"
ln -s /opt/afristock/afristock "$paquet/usr/bin/afristock"

for taille in 192 512; do
  install -Dm644 "$racine/web/icons/Icon-$taille.png" "$paquet/usr/share/icons/hicolor/${taille}x${taille}/apps/afristock.png"
done

cat > "$paquet/usr/share/applications/afristock.desktop" <<'EOF'
[Desktop Entry]
Type=Application
Name=AfriStock
GenericName=Gestion commerciale
GenericName[en]=Business management
Comment=Ventes, stock, clients et dettes
Comment[en]=Sales, stock, customers and debts
Exec=/opt/afristock/afristock
Icon=afristock
Terminal=false
Categories=Office;Finance;
EOF

taille_ko="$(du -sk "$paquet/opt" "$paquet/usr" | awk '{s+=$1} END {print s}')"
cat > "$paquet/DEBIAN/control" <<EOF
Package: afristock
Version: $version
Section: misc
Priority: optional
Architecture: amd64
Depends: libgtk-3-0t64 | libgtk-3-0, libsecret-1-0
Installed-Size: $taille_ko
Maintainer: $mainteneur
Description: AfriStock - gestion commerciale des PME
 Ventes, stock, clients et dettes, en francais et en anglais.
EOF

find "$paquet" -type d -exec chmod 755 {} +
chmod 755 "$paquet/opt/afristock/afristock"

fichier="$sortie/AfriStock-$version-amd64.deb"
dpkg-deb --build --root-owner-group "$paquet" "$fichier"
echo "Paquet : $fichier ($(du -h "$fichier" | cut -f1))"

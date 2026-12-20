#!/bin/sh
# Arma andamio_<versión>_amd64.deb en ./dist. Compila antes con ./compilar.sh si falta el ejecutable.
# Los records van a la carpeta personal de cada usuario (el lanzador define JUEGO_DATOS).
set -e
AQUI="$(cd "$(dirname "$0")/.." && pwd)"; N=andamio; U=ANDAMIO; T="Andamio"
VER=$(sed -n 's/^CONST VERSION_JUEGO = "\(.*\)"/\1/p' "$AQUI/$U.BAS")
[ -x "$AQUI/$U" ] && [ ! "$AQUI/$U.BAS" -nt "$AQUI/$U" ] || "$AQUI/compilar.sh" >/dev/null 2>&1
LIC="${QB64PE:-$HOME/Programas/qb64pe}/licenses"
TMP=$(mktemp -d); P="$TMP/${N}_${VER}_amd64"
install -d "$P/DEBIAN" "$P/usr/lib/$N" "$P/usr/games" "$P/usr/share/applications" "$P/usr/share/pixmaps" "$P/usr/share/doc/$N/licencias-qb64pe"
install -m 755 "$AQUI/$U" "$P/usr/lib/$N/$U"
install -m 644 "$AQUI/$U.BAS" "$AQUI/README.md" "$P/usr/share/doc/$N/"
install -m 644 "$AQUI/$N.png" "$P/usr/share/pixmaps/$N.png"
cp "$LIC"/license_*.txt "$P/usr/share/doc/$N/licencias-qb64pe/" 2>/dev/null || true
cat > "$P/usr/games/$N" <<S
#!/bin/sh
D="\${XDG_DATA_HOME:-\$HOME/.local/share}/$N"; mkdir -p "\$D"; cd "\$D"
JUEGO_DATOS="\$D/"; export JUEGO_DATOS
exec /usr/lib/$N/$U "\$@"
S
chmod 755 "$P/usr/games/$N"
cat > "$P/usr/share/applications/$N.desktop" <<S
[Desktop Entry]
Type=Application
Name=$T
Comment=Plataformas: subí el andamio de la bodega hasta la campana
Exec=/usr/games/$N
Icon=$N
Terminal=false
Categories=Game;ArcadeGame;
S
cat > "$P/usr/share/doc/$N/copyright" <<S
$T - (c) 2026 Carlos Mammoli - MG Digital. Licencia MIT (https://opensource.org/license/mit).
Programa original hecho en BASIC y compilado con QB64-PE.
Incluye el runtime de QB64-PE (licencia MIT y de las bibliotecas que usa: ver licencias-qb64pe/).
Código fuente: $U.BAS en este mismo directorio.
S
printf '%s (%s) unstable; urgency=low\n\n  * Versión %s. Historial completo en el repositorio.\n\n -- Carlos Mammoli <camammoli@users.noreply.github.com>  %s\n' "$N" "$VER" "$VER" "$(date -R)" | gzip -9n > "$P/usr/share/doc/$N/changelog.gz"
SIZE=$(du -sk "$P/usr" | cut -f1)
cat > "$P/DEBIAN/control" <<S
Package: $N
Version: $VER
Section: games
Priority: optional
Architecture: amd64
Depends: libc6, libstdc++6, libgcc-s1, libx11-6, libglu1-mesa, libopengl0, libasound2, fonts-dejavu-core
Installed-Size: $SIZE
Maintainer: Carlos Mammoli <camammoli@users.noreply.github.com>
Homepage: https://github.com/camammoli/$N
Description: Plataformas: subí el andamio de la bodega hasta la campana
 Juego de plataformas en una bodega mendocina: el peón sube el andamio, piso
 por piso, esquivando damajuanas, avispas y a un chivo patea-damajuanas, hasta
 tocar la campana. Dificultad progresiva y records por usuario. Hecho en BASIC (QB64-PE).
S
mkdir -p "$AQUI/dist"
if command -v fakeroot >/dev/null; then fakeroot dpkg-deb --build "$P" "$AQUI/dist/" >/dev/null; else dpkg-deb --root-owner-group --build "$P" "$AQUI/dist/" >/dev/null; fi
rm -rf "$TMP"; echo "Listo: dist/${N}_${VER}_amd64.deb"

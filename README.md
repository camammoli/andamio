# Andamio

> Repositorio espejado: [GitHub](https://github.com/camammoli/andamio) · [Codeberg](https://codeberg.org/camammoli/andamio). Se publica en los dos a la vez.

Juego de plataformas en una bodega mendocina: el peón sube el andamio, piso por piso, esquivando las damajuanas que patea el chivo, hasta tocar la campana.

![Andamio](docs/img/juego.png)

Plataformas: subí el andamio de la bodega hasta la campana. Juego original, hecho en BASIC con [QB64-PE](https://www.qb64phoenix.com/) (ventana de 1024×720, 32 bits, sonido sintetizado). Para **Linux de 64 bits** (el paquete está probado en Debian 12).

## Qué tiene
- **Subir el andamio** hasta la campana, piso por piso. Arriba a la izquierda, el chivo patea damajuanas que bajan rodando por los tirantes, caen de un piso al otro y a veces bajan por las escaleras.
- **Saltar una damajuana da puntos** (más si saltás varias de una vez). Las escaleras rotas solo las usan las damajuanas.
- **La escoba:** unos segundos barriendo, rompe todo lo que toca, pero con ella no se puede trepar.
- **Racimos** que dan puntos; el **bonus** baja con el tiempo y, si llega a cero, perdés una vida.
- **Dificultad que crece con el jugador:** aparecen las damajuanas de tinto (rebotan y bajan escaleras casi siempre) y las avispas (patrullan y te siguen). Cada nivel arma las escaleras al azar; el primero es siempre el mismo.
- **Modo demostración:** en el título el juego juega solo.
- Sonido sintetizado, partículas, records por usuario.

## Cómo se juega
| Tecla | Acción |
|---|---|
| Flechas o WASD | caminar y trepar |
| Espacio | saltar |
| P | pausa |
| M | sonido sí/no |
| A o F1 | acerca de (desde el título) |
| ESC | volver al título / salir |
| Alt+Enter | pantalla completa |

| Título | Acerca de |
|---|---|
| ![Título](docs/img/titulo.png) | ![Acerca de](docs/img/acerca.png) |

## Instalar

### Con APT (recomendado: se actualiza solo)
Como administrador:

```
mkdir -p /etc/apt/keyrings
wget -O /etc/apt/keyrings/mammoli-apt.gpg https://mammoli.ar/apt/mammoli-apt.gpg
echo "deb [signed-by=/etc/apt/keyrings/mammoli-apt.gpg] https://mammoli.ar/apt stable main" > /etc/apt/sources.list.d/mammoli.list
apt update
apt install andamio
```

Después buscalo en el menú (categoría Juegos) o corré `/usr/games/andamio`.

### Con el .deb suelto
Bajá `andamio_<versión>_amd64.deb` desde las *Releases* y, con la ruta completa: `apt install /ruta/andamio_<versión>_amd64.deb`.

### Compilando desde el código
Hace falta [QB64-PE](https://github.com/QB64-Phoenix-Edition/QB64pe) 4.x y la fuente DejaVu Sans Bold (`fonts-dejavu-core`).

```
./compilar.sh            # genera ./ANDAMIO
./ANDAMIO                  # juega (los records quedan al lado del ejecutable)
packaging/build-deb.sh   # arma el .deb en dist/
```

Para probarlo sin abrir la ventana: `./ANDAMIO --captura prefijo [segundos] [dificultad] [semilla]`.

## Records
Con el paquete instalado se guardan en `~/.local/share/andamio/ANDAMIO.TOP`, uno por usuario.

## Licencia y créditos
MIT, (c) 2026 Carlos Mammoli · MG Digital. El ejecutable incluye el runtime de QB64-PE (MIT y licencias de sus bibliotecas, ver `usr/share/doc/andamio/licencias-qb64pe/` en el paquete). Tipografía DejaVu Sans Bold (licencia libre de DejaVu/Bitstream Vera).

Más programas en https://mammoli.ar/apt/.

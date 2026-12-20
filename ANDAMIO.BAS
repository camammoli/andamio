' ANDAMIO.BAS - Juego de plataformas: subir el andamio de la bodega hasta la campana
' ------------------------------------------------------------------------------------------
' Hermano de GLOTON y VIBORITA2 (misma vitrina de QB64-PE: 32 bits con transparencia, logica
' en pasos fijos, particulas, temblor, sonido sintetizado, fuentes TrueType, records).
'   * El peon tiene que subir el andamio de la bodega, piso por piso, hasta tocar la campana.
'   * Arriba a la izquierda, el CHIVO patea damajuanas que bajan rodando por los tirantes
'     inclinados, caen de un piso al otro y a veces bajan por las escaleras (mas seguido si
'     estas abajo de ellas). Al final terminan en la acequia.
'   * Saltar una damajuana da puntos (varias en un mismo salto, mas). Las escaleras rotas solo
'     las usan las damajuanas.
'   * La ESCOBA: unos segundos barriendo, rompe todo lo que toca, pero con ella no se puede trepar.
'   * Los RACIMOS dan puntos. El BONUS baja con el tiempo: si llega a cero, se pierde una vida.
'   * Dificultad que crece con el jugador (como en GLOTON): pasar un nivel sin morir sube dos
'     escalones, con una muerte uno, con mas ninguno. Con la dificultad aparecen las damajuanas
'     de TINTO (rebotan y bajan escaleras casi siempre) y las AVISPAS (patrullan los pisos y te
'     siguen). Cada nivel arma las escaleras al azar; el nivel 1 es siempre el mismo.
'   * Modo demostracion: en el titulo juega solo (va a la escalera mas cercana y salta lo que viene).
' Teclas: flechas o WASD, ESPACIO salta, P pausa, M sonido, ESC vuelve al titulo / sale.
' Para probarlo sin abrir la ventana: ./ANDAMIO --captura prefijo [segundos] [dificultad] [semilla]
' ------------------------------------------------------------------------------------------
OPTION _EXPLICIT
$RESIZE:STRETCH

' ===================== CONFIGURACION =====================
CONST ANCHO = 1024, ALTO = 720
CONST Y_PISO0 = 694, SEP_PISOS = 98, INCLINA = 14 ' altura del piso de abajo, distancia entre pisos, inclinacion
CONST VIDAS_INICIALES = 3, VIDA_EXTRA = 10000 ' puntos para ganar una vida (una sola vez)
CONST VEL_CAMINA = 150, VEL_TREPA = 95, IMPULSO = 330, GRAVEDAD = 1150 ' pixeles por segundo
CONST VEL_DAM = 145, SUBE_DAM = 11, VEL_DAM_MAX = 270, VEL_BAJA = 125 ' damajuanas: rodando, cuanto mas por escalon, tope, por la escalera
CONST TIRO_CADA = 3.1, TIRO_BAJA = .15, TIRO_MINIMO = 1.05 ' segundos entre patada y patada del chivo
CONST BAJA_ESC = .2, BAJA_ESC_SUBE = .04, BAJA_ESC_MAX = .6, BAJA_SI_ESTAS = .25 ' probabilidad de bajar una escalera
CONST BONUS_INICIAL = 5000, BONUS_PASO = 100, BONUS_CADA = 2 ' el bonus baja 100 cada 2 segundos
CONST SEGUNDOS_ESCOBA = 8
CONST DIF_AVISPAS = 3, DIF_TINTO = 4 ' desde que escalon de dificultad aparecen
CONST SUBE_SIN_MORIR = 2, SUBE_CON_UNA = 1
CONST SEMILLA_PRIMERO = 3 ' el nivel 1 es siempre el mismo (0 = tambien al azar)
CONST FUENTE = "/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf"
CONST ARCHIVO_RECORDS = "ANDAMIO.TOP"
CONST VERSION_JUEGO = "1.1.0"
' ==========================================================

CONST META = 6 ' pisos 0 a 5 y la plataforma de la campana (6)
CONST CHIVO_X = 92, CAMPANA_X = 560, ESC_META_X = 468
CONST R_DAM = 12, MAXB = 40, MAXA = 3, MAXI = 7, MAXESC = 24, MAXP = 700, MAXT = 20
CONST DOSPI = 6.2831853, PASO_LOGICA = 1 / 120
CONST SUELO = 0, TREPANDO = 1, AIRE = 2 ' estados del jugador
CONST RUEDA = 1, BAJA = 2, CAE = 3, ACEQUIA = 4 ' estados de una damajuana

DIM SHARED fX1(META) AS SINGLE, fX2(META) AS SINGLE, fYc(META) AS SINGLE, fS(META) AS INTEGER, fInc(META) AS SINGLE
DIM SHARED escX(MAXESC) AS SINGLE, escDe(MAXESC) AS INTEGER, escRota(MAXESC) AS INTEGER, nEsc AS INTEGER
DIM SHARED jX AS SINGLE, jY AS SINGLE, jVX AS SINGLE, jVY AS SINGLE, jPaso AS SINGLE
DIM SHARED jEst AS INTEGER, jPiso AS INTEGER, jEsc AS INTEGER, jMira AS INTEGER, saltoN AS INTEGER
DIM SHARED cIzq AS INTEGER, cDer AS INTEGER, cArr AS INTEGER, cAba AS INTEGER, pideSalto AS INTEGER
DIM SHARED bAct(MAXB) AS INTEGER, bEst(MAXB) AS INTEGER, bPiso(MAXB) AS INTEGER, bUltEsc(MAXB) AS INTEGER
DIM SHARED bX(MAXB) AS SINGLE, bY(MAXB) AS SINGLE, bVX(MAXB) AS SINGLE, bVY(MAXB) AS SINGLE, bAng(MAXB) AS SINGLE
DIM SHARED bAlto(MAXB) AS SINGLE, bAltoV(MAXB) AS SINGLE, bLoca(MAXB) AS INTEGER, bLado(MAXB) AS INTEGER
DIM SHARED aAct(MAXA) AS INTEGER, aPiso(MAXA) AS INTEGER, aDir(MAXA) AS INTEGER, aLado(MAXA) AS INTEGER
DIM SHARED aX(MAXA) AS SINGLE, aY(MAXA) AS SINGLE, aCambio(MAXA) AS DOUBLE
DIM SHARED iAct(MAXI) AS INTEGER, iTipo(MAXI) AS INTEGER, iPiso(MAXI) AS INTEGER, iX(MAXI) AS SINGLE
DIM SHARED velDam AS SINGLE, velAvispa AS SINGLE, tLanza AS DOUBLE, chivoPatada AS DOUBLE, tiros AS INTEGER
DIM SHARED escobaHasta AS DOUBLE, bonus AS LONG, tBonus AS DOUBLE, campanaDesde AS DOUBLE
DIM SHARED dific AS INTEGER, muertesNivel AS INTEGER, avisoNuevo AS STRING
DIM SHARED puntos AS LONG, nivel AS INTEGER, vidas AS INTEGER, vidaDada AS INTEGER
DIM SHARED fase AS INTEGER, faseDesde AS DOUBLE, tJuego AS DOUBLE, terminado AS INTEGER, enDemo AS INTEGER
DIM SHARED pX(MAXP) AS SINGLE, pY(MAXP) AS SINGLE, pVX(MAXP) AS SINGLE, pVY(MAXP) AS SINGLE
DIM SHARED pVida(MAXP) AS SINGLE, pTam(MAXP) AS SINGLE, pCol(MAXP) AS _UNSIGNED LONG
DIM SHARED tX(MAXT) AS SINGLE, tY(MAXT) AS SINGLE, tVida(MAXT) AS SINGLE, tTxt(MAXT) AS STRING
DIM SHARED tCol(MAXT) AS _UNSIGNED LONG
DIM SHARED sacudida AS SINGLE, destello AS SINGLE, ahora AS DOUBLE
DIM SHARED lienzo AS LONG, fondo AS LONG, tablero AS LONG, fGrande AS LONG, fMedia AS LONG, fChica AS LONG
DIM SHARED recNombre(1 TO 5) AS STRING, recPuntos(1 TO 5) AS LONG, rutaRecords AS STRING
DIM SHARED silencio AS INTEGER, nombre AS STRING, puesto AS INTEGER
DIM SHARED relojBase AS DOUBLE, relojAnterior AS DOUBLE, finDesde AS DOUBLE
DIM SHARED modoCaptura AS INTEGER, prefijo AS STRING, cuadros AS LONG, capturaFin AS SINGLE

modoCaptura = (COMMAND$(1) = "--captura")
IF modoCaptura THEN
    prefijo = COMMAND$(2): IF prefijo = "" THEN prefijo = "andamio"
    capturaFin = VAL(COMMAND$(3)): IF capturaFin <= 0 THEN capturaFin = 60
    _SCREENHIDE
END IF

SCREEN _NEWIMAGE(ANCHO, ALTO, 32)
_TITLE "Andamio - QB64"
lienzo = _NEWIMAGE(ANCHO, ALTO, 32)
fondo = _NEWIMAGE(ANCHO, ALTO, 32)
tablero = _NEWIMAGE(ANCHO, ALTO, 32)
fGrande = _LOADFONT(FUENTE, 72)
fMedia = _LOADFONT(FUENTE, 26)
fChica = _LOADFONT(FUENTE, 17)
IF fGrande <= 0 THEN fGrande = 16
IF fMedia <= 0 THEN fMedia = 16
IF fChica <= 0 THEN fChica = 16
_MAPUNICODE &HC1 TO 159
_MAPUNICODE &HD3 TO 158

rutaRecords = COMMAND$(0)
rutaRecords = LEFT$(rutaRecords, _INSTRREV(rutaRecords, "/")) + ARCHIVO_RECORDS
IF ENVIRON$("JUEGO_DATOS") <> "" THEN rutaRecords = ENVIRON$("JUEGO_DATOS") + ARCHIVO_RECORDS ' instalado por apt: los records van a la carpeta del usuario
CargarRecords
RANDOMIZE TIMER
ArmarPisos
DibujarFondo

DIM modo AS INTEGER ' 0 titulo (juega solo), 1 jugando, 2 pausa, 3 fin, 4 anotar record, 5 acerca de
DIM k AS LONG, dt AS SINGLE, antes AS DOUBLE, acum AS SINGLE

modo = 0: enDemo = -1: NuevaPartida
ahora = Reloj#: antes = ahora
DO
    ahora = Reloj#
    dt = ahora - antes: antes = ahora
    IF dt > .1 THEN dt = .1

    ' ---- Teclado ----
    DO
        k = _KEYHIT
        IF k <= 0 THEN EXIT DO
        SELECT CASE modo
            CASE 0
                IF k = 13 OR k = 32 THEN modo = 1: enDemo = 0: NuevaPartida: Sonido 3
                IF k = 27 THEN SYSTEM
                IF k = 77 OR k = 109 THEN silencio = NOT silencio
                IF k = 65 OR k = 97 OR k = 15104 THEN modo = 5: finDesde = ahora ' A o F1: acerca de
            CASE 5
                IF ahora - finDesde > .4 THEN modo = 0
            CASE 1
                SELECT CASE k
                    CASE 32: pideSalto = -1
                    CASE 80, 112: modo = 2
                    CASE 77, 109: silencio = NOT silencio
                    CASE 27: modo = 0: enDemo = -1: NuevaPartida
                END SELECT
            CASE 2
                IF k = 80 OR k = 112 OR k = 32 THEN modo = 1
                IF k = 27 THEN modo = 0: enDemo = -1: NuevaPartida
            CASE 3
                IF ahora - finDesde > 1 AND (k = 13 OR k = 32 OR k = 27) THEN modo = 0: enDemo = -1: NuevaPartida
            CASE 4
                IF k = 13 THEN
                    IF LTRIM$(nombre) = "" THEN nombre = "ANONIMO"
                    recNombre(puesto) = nombre: GuardarRecords: modo = 3: finDesde = ahora - 1
                ELSEIF k = 8 THEN
                    IF LEN(nombre) > 0 THEN nombre = LEFT$(nombre, LEN(nombre) - 1)
                ELSEIF k >= 32 AND k <= 126 AND LEN(nombre) < 12 THEN
                    nombre = nombre + UCASE$(CHR$(k))
                END IF
        END SELECT
    LOOP
    IF modo = 1 THEN ' caminar y trepar: lo que esta apretado en este momento
        cIzq = _KEYDOWN(19200) OR _KEYDOWN(97) OR _KEYDOWN(65)
        cDer = _KEYDOWN(19712) OR _KEYDOWN(100) OR _KEYDOWN(68)
        cArr = _KEYDOWN(18432) OR _KEYDOWN(119) OR _KEYDOWN(87)
        cAba = _KEYDOWN(20480) OR _KEYDOWN(115) OR _KEYDOWN(83)
    END IF

    ' ---- Logica: pasos fijos de 1/120 s, aunque el dibujo vaya a otro ritmo ----
    IF modo = 0 OR modo = 1 THEN
        acum = acum + dt
        DO WHILE acum >= PASO_LOGICA
            acum = acum - PASO_LOGICA
            Logica
        LOOP
        IF terminado THEN
            IF modo = 0 THEN
                NuevaPartida
            ELSE
                modo = 3: finDesde = ahora
                puesto = PuestoRecord(puntos)
                IF puesto > 0 THEN InsertarRecord puesto: nombre = "": modo = 4
            END IF
        END IF
    END IF

    Actualizar dt
    Dibujar modo
    IF modoCaptura THEN Captura ELSE _LIMIT 60
LOOP

' ------------------------------------------------------------------------------------------

FUNCTION Reloj# ()
    ' TIMER vuelve a cero a medianoche: se acumula para que el juego no se trabe a las 00:00
    DIM t AS DOUBLE
    IF modoCaptura THEN Reloj# = cuadros / 60: EXIT FUNCTION ' reloj simulado
    t = TIMER(.001)
    IF t < relojAnterior THEN relojBase = relojBase + 86400
    relojAnterior = t
    Reloj# = relojBase + t
END FUNCTION

SUB Captura
    ' Modo de prueba: corre la demostracion sin ventana y con reloj simulado, guarda fotos en
    ' prefijo-N.png y anota lo que pasa en prefijo.log. Despues termina.
    cuadros = cuadros + 1
    IF cuadros = 150 OR cuadros MOD INT(capturaFin * 15) = 0 THEN
        _SAVEIMAGE prefijo + "-" + LTRIM$(STR$(cuadros \ 60)) + ".png", lienzo
    END IF
    IF cuadros / 60 >= capturaFin THEN
        Anotar "fin: nivel" + STR$(nivel) + ", dificultad" + STR$(dific) + ", puntos" + STR$(puntos) + ", vidas" + STR$(vidas)
        SYSTEM
    END IF
END SUB

SUB Anotar (t AS STRING)
    DIM f AS INTEGER
    IF NOT modoCaptura THEN EXIT SUB
    f = FREEFILE
    OPEN prefijo + ".log" FOR APPEND AS #f
    PRINT #f, LTRIM$(STR$(INT(tJuego))) + "s " + t
    CLOSE #f
END SUB

' ------------------------------------- Partida y niveles ----------------------------------
SUB NuevaPartida
    DIM i AS INTEGER
    puntos = 0: nivel = 1: vidas = VIDAS_INICIALES: vidaDada = 0: terminado = 0
    dific = 1: muertesNivel = 0
    IF modoCaptura AND VAL(COMMAND$(4)) > 0 THEN dific = VAL(COMMAND$(4)) ' para probar los niveles dificiles
    FOR i = 0 TO MAXP: pVida(i) = 0: NEXT
    FOR i = 0 TO MAXT: tVida(i) = 0: NEXT
    avisoNuevo = ""
    ArmarNivel
    ReiniciarPosiciones
END SUB

SUB SubirNivel
    DIM antes AS INTEGER
    Anotar "nivel" + STR$(nivel) + " completo, puntos" + STR$(puntos) + ", muertes" + STR$(muertesNivel)
    antes = dific
    IF muertesNivel = 0 THEN
        dific = dific + SUBE_SIN_MORIR
    ELSEIF muertesNivel = 1 THEN
        dific = dific + SUBE_CON_UNA
    END IF
    avisoNuevo = ""
    IF antes < DIF_AVISPAS AND dific >= DIF_AVISPAS THEN avisoNuevo = "Aparecen las AVISPAS: patrullan los pisos y te siguen"
    IF antes < DIF_TINTO AND dific >= DIF_TINTO THEN avisoNuevo = "Aparecen las damajuanas de TINTO: rebotan y bajan escaleras"
    nivel = nivel + 1: muertesNivel = 0
    ArmarNivel
    ReiniciarPosiciones
END SUB

SUB ArmarPisos
    ' Los tirantes van en zigzag: cada piso baja hacia un costado y es mas corto de ese lado,
    ' para que la damajuana caiga al piso de abajo, que baja hacia el otro.
    DIM i AS INTEGER
    FOR i = 0 TO 5
        fYc(i) = Y_PISO0 - i * SEP_PISOS: fInc(i) = INCLINA
        IF i MOD 2 = 0 THEN fS(i) = -1 ELSE fS(i) = 1
        IF fS(i) = 1 THEN fX1(i) = 40: fX2(i) = 914 ELSE fX1(i) = 110: fX2(i) = 984
    NEXT
    fX1(0) = 70: fX2(0) = 1004: fInc(0) = 6 ' el de abajo: casi plano, termina en la acequia
    fYc(META) = fYc(5) - 92: fX1(META) = 420: fX2(META) = 604: fS(META) = 0: fInc(META) = 0
END SUB

FUNCTION PisoY! (i AS INTEGER, x AS SINGLE)
    ' Altura de la superficie del piso i en la columna x
    PisoY! = fYc(i) + fS(i) * fInc(i) * (x - 512) / 512
END FUNCTION

SUB ArmarNivel
    DIM g AS INTEGER, k AS INTEGER, nSanas AS INTEGER, nRotas AS INTEGER, intento AS INTEGER
    DIM lo AS SINGLE, hi AS SINGLE, x AS SINGLE, ok AS INTEGER, j AS INTEGER, i AS INTEGER
    IF nivel = 1 AND SEMILLA_PRIMERO > 0 THEN
        IF modoCaptura AND VAL(COMMAND$(5)) > 0 THEN RANDOMIZE USING VAL(COMMAND$(5)) ELSE RANDOMIZE USING SEMILLA_PRIMERO
    END IF
    nEsc = 0
    FOR g = 0 TO 4 ' escaleras entre el piso g y el g+1
        lo = fX1(g): IF fX1(g + 1) > lo THEN lo = fX1(g + 1)
        hi = fX2(g): IF fX2(g + 1) < hi THEN hi = fX2(g + 1)
        lo = lo + 40: hi = hi - 40
        IF g = 4 THEN lo = 230 ' lejos del chivo
        nSanas = 1: IF RND < .55 - .05 * dific THEN nSanas = 2
        nRotas = 1: IF RND < .25 + .08 * dific THEN nRotas = 2
        FOR k = 1 TO nSanas + nRotas
            FOR intento = 1 TO 80
                x = INT(lo + RND * (hi - lo))
                ok = -1
                FOR j = 0 TO nEsc - 1
                    IF escDe(j) = g AND ABS(escX(j) - x) < 110 THEN ok = 0
                NEXT
                IF ok THEN EXIT FOR
            NEXT
            escX(nEsc) = x: escDe(nEsc) = g: escRota(nEsc) = (k > nSanas)
            nEsc = nEsc + 1
        NEXT
    NEXT
    escX(nEsc) = ESC_META_X: escDe(nEsc) = 5: escRota(nEsc) = 0: nEsc = nEsc + 1 ' la de la campana

    ' Escobas y racimos
    FOR i = 0 TO MAXI: iAct(i) = 0: NEXT
    PonerItem 0, 1, 1 + INT(RND * 2)
    IF dific >= 4 THEN PonerItem 1, 1, 3 + INT(RND * 2)
    PonerItem 2, 2, 1 + INT(RND * 2)
    PonerItem 3, 2, 3
    PonerItem 4, 2, 4 + INT(RND * 2)

    velDam = VEL_DAM + SUBE_DAM * (dific - 1): IF velDam > VEL_DAM_MAX THEN velDam = VEL_DAM_MAX
    velAvispa = 55 + 8 * dific: IF velAvispa > 125 THEN velAvispa = 125
    IF nivel = 1 AND SEMILLA_PRIMERO > 0 THEN RANDOMIZE TIMER
    ArmarTablero
END SUB

SUB PonerItem (i AS INTEGER, tipo AS INTEGER, piso AS INTEGER)
    DIM intento AS INTEGER, x AS SINGLE, ok AS INTEGER, k AS INTEGER
    FOR intento = 1 TO 60
        x = fX1(piso) + 60 + RND * (fX2(piso) - fX1(piso) - 120)
        ok = -1
        FOR k = 0 TO nEsc - 1
            IF (escDe(k) = piso OR escDe(k) = piso - 1) AND ABS(escX(k) - x) < 40 THEN ok = 0
        NEXT
        IF piso = 5 AND x < 260 THEN ok = 0
        IF ok THEN EXIT FOR
    NEXT
    iAct(i) = -1: iTipo(i) = tipo: iPiso(i) = piso: iX(i) = x
END SUB

SUB ReiniciarPosiciones
    DIM i AS INTEGER, n AS INTEGER
    FOR i = 0 TO MAXB: bAct(i) = 0: NEXT
    jX = 200: jPiso = 0: jY = PisoY(0, jX): jEst = SUELO: jMira = 1: jVX = 0: jVY = 0
    escobaHasta = 0: saltoN = 0: pideSalto = 0
    bonus = BONUS_INICIAL + 250 * (dific - 1): IF bonus > 8000 THEN bonus = 8000
    ' Avispas: ninguna al principio; despues una cada dos escalones, hasta tres
    FOR i = 0 TO MAXA: aAct(i) = 0: NEXT
    IF dific >= DIF_AVISPAS THEN n = (dific - 1) \ 2 ELSE n = 0
    IF n > MAXA + 1 THEN n = MAXA + 1
    FOR i = 0 TO n - 1
        aAct(i) = -1: aPiso(i) = 2 + (i MOD 3)
        aX(i) = fX1(aPiso(i)) + 80 + RND * (fX2(aPiso(i)) - fX1(aPiso(i)) - 160)
        aY(i) = PisoY(aPiso(i), aX(i)) - 18
        aDir(i) = 1: IF RND < .5 THEN aDir(i) = -1
        aCambio(i) = tJuego + 6 + RND * 6
    NEXT
    fase = 0: faseDesde = tJuego
END SUB

' ------------------------------------------ Logica ----------------------------------------
SUB Logica
    tJuego = tJuego + PASO_LOGICA
    SELECT CASE fase
        CASE 0 ' cartel de "a trepar"
            IF tJuego - faseDesde > 1.8 THEN fase = 1: faseDesde = tJuego: tLanza = tJuego + 1: tBonus = tJuego
        CASE 1
            IF enDemo THEN Piloto
            MoverJugador
            Lanzar
            MoverDamajuanas
            MoverAvispas
            Choques
            IF fase = 1 AND tJuego - tBonus >= BONUS_CADA THEN
                tBonus = tBonus + BONUS_CADA
                bonus = bonus - BONUS_PASO
                IF bonus <= 0 THEN bonus = 0: Flotante jX, jY - 50, "¡SE ACABÓ EL TIEMPO!", _RGB32(255, 120, 90): Morir
            END IF
        CASE 2 ' muerto
            IF tJuego - faseDesde > 2.2 AND NOT terminado THEN
                vidas = vidas - 1
                IF vidas <= 0 THEN
                    Anotar "fin del juego en nivel" + STR$(nivel)
                    terminado = -1
                ELSE
                    ReiniciarPosiciones
                END IF
            END IF
        CASE 3 ' llego a la campana
            MoverDamajuanas
            IF tJuego - faseDesde > 3.2 THEN SubirNivel
    END SELECT
END SUB

FUNCTION EscaleraCerca% (g AS INTEGER)
    ' Escalera sana entre el piso g y el g+1 que este al alcance del jugador (-1 si no hay)
    DIM k AS INTEGER
    EscaleraCerca% = -1
    IF g < 0 THEN EXIT FUNCTION
    FOR k = 0 TO nEsc - 1
        IF escDe(k) = g AND escRota(k) = 0 AND ABS(escX(k) - jX) < 10 THEN EscaleraCerca% = k: EXIT FUNCTION
    NEXT
END FUNCTION

SUB MoverJugador
    DIM dx AS INTEGER, k AS INTEGER, arriba AS SINGLE, abajo AS SINGLE, conEscoba AS INTEGER
    conEscoba = (escobaHasta > tJuego)
    SELECT CASE jEst
        CASE SUELO
            dx = 0
            IF cIzq THEN dx = -1
            IF cDer THEN dx = 1
            IF dx <> 0 THEN jMira = dx: jX = jX + dx * VEL_CAMINA * PASO_LOGICA: jPaso = jPaso + PASO_LOGICA * 14
            IF jX < fX1(jPiso) + 8 THEN jX = fX1(jPiso) + 8
            IF jX > fX2(jPiso) - 8 THEN jX = fX2(jPiso) - 8
            jY = PisoY(jPiso, jX)
            IF pideSalto THEN
                jEst = AIRE: jVY = -IMPULSO: jVX = dx * VEL_CAMINA: saltoN = 0: Sonido 1
            ELSEIF cArr AND NOT conEscoba THEN
                k = EscaleraCerca(jPiso)
                IF k >= 0 THEN jEst = TREPANDO: jEsc = k: jX = escX(k)
            ELSEIF cAba AND NOT conEscoba THEN
                k = EscaleraCerca(jPiso - 1)
                IF k >= 0 THEN jEst = TREPANDO: jEsc = k: jX = escX(k): jPiso = jPiso - 1: jY = jY + 3
            END IF
        CASE TREPANDO ' mientras trepa, jPiso es el piso de abajo de la escalera
            arriba = PisoY(escDe(jEsc) + 1, jX): abajo = PisoY(escDe(jEsc), jX)
            IF cArr THEN jY = jY - VEL_TREPA * PASO_LOGICA: jPaso = jPaso + PASO_LOGICA * 10
            IF cAba THEN jY = jY + VEL_TREPA * PASO_LOGICA: jPaso = jPaso + PASO_LOGICA * 10
            IF jY <= arriba THEN
                jY = arriba: jEst = SUELO: jPiso = escDe(jEsc) + 1
                IF jPiso = META THEN LlegoArriba
            ELSEIF jY >= abajo THEN
                jY = abajo: jEst = SUELO: jPiso = escDe(jEsc)
            END IF
        CASE AIRE
            jX = jX + jVX * PASO_LOGICA
            IF jX < fX1(jPiso) + 8 THEN jX = fX1(jPiso) + 8
            IF jX > fX2(jPiso) - 8 THEN jX = fX2(jPiso) - 8
            jVY = jVY + GRAVEDAD * PASO_LOGICA: jY = jY + jVY * PASO_LOGICA
            IF jVY > 0 AND jY >= PisoY(jPiso, jX) THEN jY = PisoY(jPiso, jX): jEst = SUELO
    END SELECT
    pideSalto = 0
    ' Agarrar escobas y racimos
    IF jEst <> TREPANDO THEN
        FOR k = 0 TO MAXI
            IF iAct(k) AND iPiso(k) = jPiso AND ABS(iX(k) - jX) < 16 THEN
                iAct(k) = 0
                IF iTipo(k) = 1 THEN
                    escobaHasta = tJuego + SEGUNDOS_ESCOBA: Sonido 7
                    Flotante iX(k), PisoY(jPiso, iX(k)) - 40, "¡ESCOBA!", _RGB32(255, 220, 120)
                ELSE
                    Sumar 300 + 100 * (nivel MOD 5): Sonido 7
                    Flotante iX(k), PisoY(jPiso, iX(k)) - 40, LTRIM$(STR$(300 + 100 * (nivel MOD 5))), _RGB32(220, 140, 255)
                    Explosion iX(k), PisoY(jPiso, iX(k)) - 20, 16, _RGB32(170, 60, 200), 120
                END IF
            END IF
        NEXT
    END IF
END SUB

SUB LlegoArriba
    fase = 3: faseDesde = tJuego: campanaDesde = tJuego
    Sumar bonus
    Flotante CAMPANA_X, fYc(META) - 70, "BONUS " + LTRIM$(STR$(bonus)), _RGB32(255, 230, 90)
    Explosion CAMPANA_X, fYc(META) - 40, 60, _RGB32(255, 210, 80), 260
    destello = .5
    Sonido 8
END SUB

SUB Lanzar
    DIM b AS INTEGER, espera AS SINGLE
    IF tJuego < tLanza THEN EXIT SUB
    FOR b = 0 TO MAXB
        IF bAct(b) = 0 THEN EXIT FOR
    NEXT
    IF b > MAXB THEN EXIT SUB
    bAct(b) = -1: bEst(b) = RUEDA: bPiso(b) = 5: bX(b) = CHIVO_X + 34: bVX(b) = 0
    bY(b) = PisoY(5, bX(b)) - R_DAM: bAng(b) = 0: bUltEsc(b) = -1: bAlto(b) = 0: bAltoV(b) = 0
    bLoca(b) = 0
    IF dific >= DIF_TINTO AND RND < .1 + .03 * dific THEN bLoca(b) = -1
    bLado(b) = SGN(bX(b) - jX)
    chivoPatada = tJuego: tiros = tiros + 1
    IF tiros MOD 5 = 0 THEN Flotante CHIVO_X + 10, PisoY(5, CHIVO_X) - 58, "¡BEEE!", _RGB32(240, 240, 240)
    espera = TIRO_CADA - TIRO_BAJA * (dific - 1): IF espera < TIRO_MINIMO THEN espera = TIRO_MINIMO
    tLanza = tJuego + espera * (.75 + RND * .5)
END SUB

SUB MoverDamajuanas
    DIM b AS INTEGER, k AS INTEGER, v AS SINGLE, p AS SINGLE
    FOR b = 0 TO MAXB
        IF bAct(b) THEN
            SELECT CASE bEst(b)
                CASE RUEDA
                    v = velDam: IF bLoca(b) THEN v = v * 1.12
                    bX(b) = bX(b) + fS(bPiso(b)) * v * PASO_LOGICA
                    bAng(b) = bAng(b) + fS(bPiso(b)) * v * PASO_LOGICA / R_DAM
                    ' saltitos: al caer de un piso, y siempre las de tinto
                    bAlto(b) = bAlto(b) + bAltoV(b) * PASO_LOGICA: bAltoV(b) = bAltoV(b) - GRAVEDAD * PASO_LOGICA
                    IF bAlto(b) <= 0 THEN
                        bAlto(b) = 0: bAltoV(b) = 0
                        IF bLoca(b) THEN bAltoV(b) = 200 + RND * 120
                    END IF
                    bY(b) = PisoY(bPiso(b), bX(b)) - R_DAM - bAlto(b)
                    ' escaleras hacia abajo
                    IF bPiso(b) > 0 AND bAlto(b) = 0 THEN
                        FOR k = 0 TO nEsc - 1
                            IF escDe(k) = bPiso(b) - 1 AND k <> bUltEsc(b) AND ABS(escX(k) - bX(b)) < 3 THEN
                                bUltEsc(b) = k
                                p = BAJA_ESC + BAJA_ESC_SUBE * (dific - 1): IF p > BAJA_ESC_MAX THEN p = BAJA_ESC_MAX
                                IF bLoca(b) THEN p = .75
                                IF jPiso < bPiso(b) AND ABS(jX - bX(b)) < 170 THEN p = p + BAJA_SI_ESTAS
                                IF RND < p THEN bEst(b) = BAJA: bX(b) = escX(k)
                                EXIT FOR
                            END IF
                        NEXT
                    END IF
                    ' fin del tirante: se cae
                    IF bEst(b) = RUEDA THEN
                        IF (fS(bPiso(b)) = 1 AND bX(b) > fX2(bPiso(b)) + 4) OR (fS(bPiso(b)) = -1 AND bX(b) < fX1(bPiso(b)) - 4) THEN
                            bVX(b) = fS(bPiso(b)) * 55: bVY(b) = 0
                            IF bPiso(b) = 0 THEN bEst(b) = ACEQUIA ELSE bEst(b) = CAE: bPiso(b) = bPiso(b) - 1
                        END IF
                    END IF
                CASE BAJA
                    bY(b) = bY(b) + VEL_BAJA * PASO_LOGICA
                    bAng(b) = bAng(b) + PASO_LOGICA * 3
                    IF bY(b) + R_DAM >= PisoY(bPiso(b) - 1, bX(b)) THEN
                        bPiso(b) = bPiso(b) - 1: bEst(b) = RUEDA: bUltEsc(b) = -1: bAltoV(b) = 120
                        bY(b) = PisoY(bPiso(b), bX(b)) - R_DAM
                    END IF
                CASE CAE
                    bVY(b) = bVY(b) + GRAVEDAD * PASO_LOGICA
                    bX(b) = bX(b) + bVX(b) * PASO_LOGICA: bY(b) = bY(b) + bVY(b) * PASO_LOGICA
                    bAng(b) = bAng(b) + SGN(bVX(b)) * PASO_LOGICA * 6
                    IF bY(b) + R_DAM >= PisoY(bPiso(b), bX(b)) THEN
                        bEst(b) = RUEDA: bUltEsc(b) = -1: bAltoV(b) = 170: bAlto(b) = 0
                        bY(b) = PisoY(bPiso(b), bX(b)) - R_DAM
                    END IF
                CASE ACEQUIA
                    bVY(b) = bVY(b) + GRAVEDAD * PASO_LOGICA
                    bX(b) = bX(b) + bVX(b) * PASO_LOGICA: bY(b) = bY(b) + bVY(b) * PASO_LOGICA
                    IF bY(b) > ALTO - 16 THEN
                        bAct(b) = 0
                        Explosion bX(b), ALTO - 18, 18, _RGB32(120, 190, 255), 160
                    END IF
            END SELECT
            IF bX(b) < -40 OR bX(b) > ANCHO + 40 THEN bAct(b) = 0
        END IF
    NEXT
END SUB

SUB MoverAvispas
    DIM i AS INTEGER, v AS SINGLE, obj AS SINGLE, d AS SINGLE
    FOR i = 0 TO MAXA
        IF aAct(i) THEN
            v = velAvispa
            IF aPiso(i) = jPiso AND jEst <> TREPANDO THEN ' te vio: va hacia vos
                aDir(i) = SGN(jX - aX(i)): IF aDir(i) = 0 THEN aDir(i) = 1
                v = v * 1.15
            END IF
            aX(i) = aX(i) + aDir(i) * v * PASO_LOGICA
            IF aX(i) < fX1(aPiso(i)) + 10 THEN aX(i) = fX1(aPiso(i)) + 10: aDir(i) = 1
            IF aX(i) > fX2(aPiso(i)) - 10 THEN aX(i) = fX2(aPiso(i)) - 10: aDir(i) = -1
            ' cada tanto se cambia de piso, hacia donde estas vos
            IF tJuego > aCambio(i) THEN
                aCambio(i) = tJuego + 7 + RND * 5
                IF jPiso > aPiso(i) AND aPiso(i) < 5 THEN aPiso(i) = aPiso(i) + 1
                IF jPiso < aPiso(i) AND aPiso(i) > 1 THEN aPiso(i) = aPiso(i) - 1
                IF aX(i) < fX1(aPiso(i)) + 10 THEN aX(i) = fX1(aPiso(i)) + 10
                IF aX(i) > fX2(aPiso(i)) - 10 THEN aX(i) = fX2(aPiso(i)) - 10
            END IF
            obj = PisoY(aPiso(i), aX(i)) - 16 + SIN(tJuego * 5 + i * 2) * 4
            d = obj - aY(i)
            IF ABS(d) < 90 * PASO_LOGICA THEN aY(i) = obj ELSE aY(i) = aY(i) + SGN(d) * 90 * PASO_LOGICA
        END IF
    NEXT
END SUB

FUNCTION Toca% (cx AS SINGLE, cy AS SINGLE, r AS SINGLE)
    ' Circulo contra el cuerpo del jugador (un rectangulo un poco mas chico que el dibujo)
    DIM qx AS SINGLE, qy AS SINGLE
    qx = cx: IF qx < jX - 7 THEN qx = jX - 7
    IF qx > jX + 7 THEN qx = jX + 7
    qy = cy: IF qy < jY - 28 THEN qy = jY - 28
    IF qy > jY - 3 THEN qy = jY - 3
    Toca% = ((cx - qx) ^ 2 + (cy - qy) ^ 2 < r * r)
END FUNCTION

FUNCTION EnLaEscoba% (cx AS SINGLE, cy AS SINGLE, r AS SINGLE)
    EnLaEscoba% = 0
    IF escobaHasta <= tJuego OR jEst = TREPANDO THEN EXIT FUNCTION
    EnLaEscoba% = ((cx - (jX + jMira * 22)) ^ 2 + (cy - (jY - 14)) ^ 2 < (r + 20) ^ 2)
END FUNCTION

SUB Choques
    DIM b AS INTEGER, i AS INTEGER, lado AS INTEGER, p AS LONG
    FOR b = 0 TO MAXB
        IF bAct(b) THEN
            IF EnLaEscoba(bX(b), bY(b), R_DAM) THEN
                bAct(b) = 0: Sumar 300: Sonido 5: sacudida = 4
                Explosion bX(b), bY(b), 30, _RGB32(60, 170, 90), 220
                IF bLoca(b) THEN Explosion bX(b), bY(b), 20, _RGB32(170, 20, 50), 180
                Flotante bX(b), bY(b) - 20, "300", _RGB32(255, 255, 255)
            ELSEIF Toca(bX(b), bY(b), R_DAM - 2) THEN
                Morir: EXIT SUB
            ELSE
                ' ¿la salto?
                lado = SGN(bX(b) - jX)
                IF jEst = AIRE AND bEst(b) = RUEDA AND bPiso(b) = jPiso AND lado <> 0 AND bLado(b) <> 0 AND lado <> bLado(b) THEN
                    saltoN = saltoN + 1
                    p = 100: IF saltoN = 2 THEN p = 300
                    IF saltoN >= 3 THEN p = 800
                    Sumar p: Sonido 2
                    Flotante jX, jY - 44, LTRIM$(STR$(p)), _RGB32(255, 240, 150)
                END IF
                bLado(b) = lado
            END IF
        END IF
    NEXT
    FOR i = 0 TO MAXA
        IF aAct(i) THEN
            IF EnLaEscoba(aX(i), aY(i), 8) THEN
                aAct(i) = 0: Sumar 500: Sonido 5: sacudida = 4
                Explosion aX(i), aY(i), 26, _RGB32(255, 220, 40), 200
                Flotante aX(i), aY(i) - 20, "500", _RGB32(255, 255, 255)
            ELSEIF Toca(aX(i), aY(i), 8) THEN
                Morir: EXIT SUB
            ELSE
                lado = SGN(aX(i) - jX)
                IF jEst = AIRE AND aPiso(i) = jPiso AND lado <> 0 AND aLado(i) <> 0 AND lado <> aLado(i) THEN
                    Sumar 200: Sonido 2: Flotante jX, jY - 44, "200", _RGB32(255, 240, 150)
                END IF
                aLado(i) = lado
            END IF
        END IF
    NEXT
    ' El chivo patea a quien se le acerque
    IF jPiso = 5 AND jEst <> TREPANDO AND jX < CHIVO_X + 30 THEN Morir
END SUB

SUB Morir
    IF fase <> 1 THEN EXIT SUB
    fase = 2: faseDesde = tJuego: muertesNivel = muertesNivel + 1
    Anotar "muere en piso" + STR$(jPiso) + " (nivel" + STR$(nivel) + ", vidas" + STR$(vidas) + ", puntos" + STR$(puntos) + ")"
    sacudida = 9: destello = .35
    Explosion jX, jY - 15, 40, _RGB32(255, 200, 120), 200
    Sonido 4
END SUB

SUB Sumar (p AS LONG)
    puntos = puntos + p
    IF NOT vidaDada AND puntos >= VIDA_EXTRA THEN
        vidaDada = -1: vidas = vidas + 1: Sonido 6
        Flotante jX, jY - 70, "¡VIDA EXTRA!", _RGB32(120, 255, 140)
    END IF
END SUB

SUB Piloto
    ' Modo demostracion: va a buscar la escoba si esta cerca, si no a la escalera sana mas
    ' cercana, y salta lo que viene rodando cuando falta poco para que lo toque.
    DIM i AS INTEGER, k AS INTEGER, b AS INTEGER, objetivo AS SINGLE, mejor AS SINGLE, d AS SINGLE
    DIM vj AS SINGLE, vb AS SINGLE, cierre AS SINGLE, dx AS SINGLE
    cIzq = 0: cDer = 0: cArr = 0: cAba = 0
    IF jEst = AIRE THEN EXIT SUB
    IF jEst = TREPANDO THEN cArr = -1: EXIT SUB
    objetivo = -1: mejor = 99999
    FOR i = 0 TO MAXI
        IF iAct(i) AND iPiso(i) = jPiso THEN
            d = ABS(iX(i) - jX)
            IF (iTipo(i) = 1 AND d < 230 AND escobaHasta < tJuego) OR (iTipo(i) = 2 AND d < 130) THEN
                IF d < mejor THEN mejor = d: objetivo = iX(i)
            END IF
        END IF
    NEXT
    IF objetivo < 0 THEN
        FOR k = 0 TO nEsc - 1
            IF escDe(k) = jPiso AND escRota(k) = 0 THEN
                d = ABS(escX(k) - jX)
                IF d < mejor THEN mejor = d: objetivo = escX(k)
            END IF
        NEXT
    END IF
    IF objetivo >= 0 THEN
        IF objetivo > jX + 2 THEN
            cDer = -1
        ELSEIF objetivo < jX - 2 THEN
            cIzq = -1
        ELSE
            cArr = -1
        END IF
    END IF
    vj = 0: IF cDer THEN vj = VEL_CAMINA
    IF cIzq THEN vj = -VEL_CAMINA
    FOR b = 0 TO MAXB
        IF bAct(b) AND bEst(b) = RUEDA AND bPiso(b) = jPiso THEN
            dx = bX(b) - jX: vb = fS(bPiso(b)) * velDam
            cierre = (vj - vb) * SGN(dx)
            IF cierre > 0 AND ABS(dx) / cierre < .3 THEN pideSalto = -1
        END IF
    NEXT
    FOR i = 0 TO MAXA
        IF aAct(i) AND aPiso(i) = jPiso THEN
            dx = aX(i) - jX: vb = aDir(i) * velAvispa * 1.15
            cierre = (vj - vb) * SGN(dx)
            IF cierre > 0 AND ABS(dx) / cierre < .28 THEN pideSalto = -1
        END IF
    NEXT
END SUB

' ----------------------------------------- Efectos ----------------------------------------
SUB Explosion (x AS SINGLE, y AS SINGLE, n AS INTEGER, col AS _UNSIGNED LONG, vel AS SINGLE)
    DIM i AS INTEGER, k AS INTEGER, a AS SINGLE, v AS SINGLE
    FOR k = 1 TO n
        FOR i = 0 TO MAXP
            IF pVida(i) <= 0 THEN EXIT FOR
        NEXT
        IF i > MAXP THEN EXIT SUB
        a = RND * DOSPI: v = vel * (.3 + RND * .7)
        pX(i) = x: pY(i) = y: pVX(i) = COS(a) * v: pVY(i) = SIN(a) * v - vel * .3
        pVida(i) = .5 + RND * .6: pTam(i) = 1.5 + RND * 2.5: pCol(i) = col
    NEXT
END SUB

SUB Flotante (x AS SINGLE, y AS SINGLE, t AS STRING, col AS _UNSIGNED LONG)
    DIM i AS INTEGER
    FOR i = 0 TO MAXT
        IF tVida(i) <= 0 THEN tX(i) = x: tY(i) = y: tTxt(i) = t: tCol(i) = col: tVida(i) = 1.4: EXIT SUB
    NEXT
END SUB

SUB Actualizar (dt AS SINGLE)
    DIM i AS INTEGER
    FOR i = 0 TO MAXP
        IF pVida(i) > 0 THEN
            pVida(i) = pVida(i) - dt
            pVY(i) = pVY(i) + 500 * dt
            pX(i) = pX(i) + pVX(i) * dt: pY(i) = pY(i) + pVY(i) * dt
        END IF
    NEXT
    FOR i = 0 TO MAXT
        IF tVida(i) > 0 THEN tVida(i) = tVida(i) - dt: tY(i) = tY(i) - 40 * dt
    NEXT
    sacudida = sacudida * (1 - 6 * dt): IF sacudida < .2 THEN sacudida = 0
    destello = destello - 2 * dt: IF destello < 0 THEN destello = 0
END SUB

SUB Sonido (tipo AS INTEGER)
    IF silencio OR enDemo OR modoCaptura THEN EXIT SUB
    IF _SNDRAWLEN > .25 AND tipo <> 8 AND tipo <> 4 THEN EXIT SUB
    SELECT CASE tipo
        CASE 1: Tono 260, 620, .09, .14, 0 ' salto
        CASE 2: Tono 660, 660, .05, .16, 0: Tono 990, 990, .08, .16, 0 ' salto una damajuana
        CASE 3: Tono 392, 392, .07, .18, 0: Tono 523, 523, .07, .18, 0: Tono 659, 659, .07, .18, 0: Tono 784, 784, .16, .18, 0
        CASE 4: Tono 700, 60, 1, .25, 0: Tono 0, 0, .25, .2, -1 ' muere
        CASE 5: Tono 0, 0, .06, .25, -1: Tono 900, 300, .1, .18, 0 ' escobazo
        CASE 6: Tono 523, 523, .08, .18, 0: Tono 784, 784, .08, .18, 0: Tono 1047, 1047, .2, .18, 0 ' vida extra
        CASE 7: Tono 660, 660, .06, .2, 0: Tono 880, 880, .06, .2, 0: Tono 1320, 1320, .12, .2, 0 ' escoba o racimo
        CASE 8: Campanada: Campanada ' la campana
    END SELECT
END SUB

SUB Campanada
    ' Campana: varios armonicos que se apagan despacio
    DIM n AS LONG, k AS LONG, t AS SINGLE, s AS SINGLE, tasa AS LONG
    tasa = _SNDRATE: n = .9 * tasa
    FOR k = 0 TO n - 1
        t = k / tasa
        s = (SIN(DOSPI * 660 * t) * .5 + SIN(DOSPI * 1320 * t) * .25 + SIN(DOSPI * 1584 * t) * .18 + SIN(DOSPI * 2200 * t) * .08) * EXP(-t * 4) * .4
        _SNDRAW s
    NEXT
END SUB

SUB Tono (f1 AS SINGLE, f2 AS SINGLE, dur AS SINGLE, vol AS SINGLE, ruido AS INTEGER)
    ' Onda medio cuadrada (sonido "de computadora vieja") con barrido de frecuencia y caida de volumen
    DIM n AS LONG, k AS LONG, f AS SINGLE, ang AS SINGLE, a AS SINGLE, s AS SINGLE, tasa AS LONG
    tasa = _SNDRATE: n = dur * tasa
    FOR k = 0 TO n - 1
        f = f1 + (f2 - f1) * k / n
        ang = ang + DOSPI * f / tasa
        a = vol * (1 - k / n)
        IF ruido THEN
            s = a * (RND * 2 - 1)
        ELSE
            s = a * (.6 * SGN(SIN(ang)) + .4 * SIN(ang))
        END IF
        _SNDRAW s
    NEXT
END SUB

' ------------------------------------------ Dibujo -----------------------------------------
FUNCTION HSV~& (h AS SINGLE, s AS SINGLE, v AS SINGLE)
    DIM c AS SINGLE, x AS SINGLE, m AS SINGLE, r AS SINGLE, g AS SINGLE, b AS SINGLE, hh AS SINGLE
    hh = h - INT(h / 360) * 360
    c = v * s: x = c * (1 - ABS((hh / 60) - 2 * INT((hh / 60) / 2) - 1)): m = v - c
    SELECT CASE INT(hh / 60)
        CASE 0: r = c: g = x
        CASE 1: r = x: g = c
        CASE 2: g = c: b = x
        CASE 3: g = x: b = c
        CASE 4: r = x: b = c
        CASE ELSE: r = c: b = x
    END SELECT
    HSV~& = _RGB32((r + m) * 255, (g + m) * 255, (b + m) * 255)
END FUNCTION

SUB Disco (x AS SINGLE, y AS SINGLE, r AS SINGLE, col AS _UNSIGNED LONG)
    Ovalo x, y, r, r, col
END SUB

SUB Ovalo (x AS SINGLE, y AS SINGLE, rx AS SINGLE, ry AS SINGLE, col AS _UNSIGNED LONG)
    DIM yy AS INTEGER, w AS SINGLE
    FOR yy = -INT(ry) TO INT(ry)
        w = 1 - (yy / ry) ^ 2
        IF w >= 0 THEN w = rx * SQR(w): LINE (x - w, y + yy)-(x + w, y + yy), col
    NEXT
END SUB

SUB Grueso (x1 AS SINGLE, y1 AS SINGLE, x2 AS SINGLE, y2 AS SINGLE, col AS _UNSIGNED LONG)
    ' Linea de 2 pixeles de ancho
    LINE (x1, y1)-(x2, y2), col
    LINE (x1 + 1, y1)-(x2 + 1, y2), col
    LINE (x1, y1 + 1)-(x2, y2 + 1), col
END SUB

FUNCTION Ac$ (s AS STRING)
    ' El texto del programa esta en UTF-8; QB64 dibuja con la tabla de caracteres de DOS (437)
    DIM t AS STRING, i AS INTEGER, c AS INTEGER, c2 AS INTEGER
    i = 1
    DO WHILE i <= LEN(s)
        c = ASC(s, i)
        IF c = 195 AND i < LEN(s) THEN
            c2 = ASC(s, i + 1): i = i + 1
            SELECT CASE c2
                CASE 161: t = t + CHR$(160)
                CASE 169: t = t + CHR$(130)
                CASE 173: t = t + CHR$(161)
                CASE 179: t = t + CHR$(162)
                CASE 186: t = t + CHR$(163)
                CASE 177: t = t + CHR$(164)
                CASE 145: t = t + CHR$(165)
                CASE 137: t = t + CHR$(144)
                CASE 129: t = t + CHR$(159)
                CASE 147: t = t + CHR$(158)
                CASE ELSE: t = t + "?"
            END SELECT
        ELSEIF c = 194 AND i < LEN(s) THEN
            c2 = ASC(s, i + 1): i = i + 1
            SELECT CASE c2
                CASE 161: t = t + CHR$(173)
                CASE 191: t = t + CHR$(168)
                CASE 183: t = t + CHR$(250)
                CASE ELSE: t = t + "?"
            END SELECT
        ELSE
            t = t + CHR$(c)
        END IF
        i = i + 1
    LOOP
    Ac$ = t
END FUNCTION

SUB Texto (x AS SINGLE, y AS SINGLE, t AS STRING, f AS LONG, col AS _UNSIGNED LONG, centrado AS INTEGER)
    DIM s AS STRING, xx AS SINGLE
    s = Ac$(t)
    _FONT f
    COLOR _RGBA32(0, 0, 0, _ALPHA32(col) * .7), 0
    IF centrado THEN xx = (ANCHO - _PRINTWIDTH(s)) / 2 ELSE xx = x
    _PRINTSTRING (xx + 2, y + 2), s
    Acentos xx + 2, y + 2, s, _RGBA32(0, 0, 0, _ALPHA32(col) * .7)
    COLOR col, 0
    _PRINTSTRING (xx, y), s
    Acentos xx, y, s, col
END SUB

SUB Acentos (x AS SINGLE, y AS SINGLE, s AS STRING, col AS _UNSIGNED LONG)
    ' QB64 recorta lo que sobresale por arriba de las mayusculas: la tilde de E, A y O se dibuja aparte
    DIM i AS INTEGER, c AS INTEGER, h AS SINGLE, ax AS SINGLE, k AS SINGLE
    h = _FONTHEIGHT
    FOR i = 1 TO LEN(s)
        c = ASC(s, i)
        IF c = 144 OR c = 158 OR c = 159 THEN
            ax = x + _PRINTWIDTH(LEFT$(s, i - 1)) + _PRINTWIDTH(CHR$(c)) / 2
            FOR k = 0 TO h * .07 STEP .5
                LINE (ax - h * .06 + k, y + h * .16)-(ax + h * .04 + k, y + h * .02), col
            NEXT
        END IF
    NEXT
END SUB

SUB DibujarFondo
    ' Atardecer en Mendoza: cielo, luna, la cordillera nevada y la bodega atras (se hace una vez)
    DIM y AS INTEGER, x AS INTEGER, t AS SINGLE, h AS SINGLE, i AS INTEGER
    _DEST fondo
    FOR y = 0 TO ALTO - 1
        t = y / ALTO
        IF t < .6 THEN
            LINE (0, y)-(ANCHO - 1, y), _RGB32(10 + 60 * t, 12 + 30 * t, 38 + 50 * t)
        ELSE
            LINE (0, y)-(ANCHO - 1, y), _RGB32(46 + 360 * (t - .6), 30 + 120 * (t - .6), 68 - 20 * (t - .6))
        END IF
    NEXT
    FOR i = 1 TO 160
        x = RND * ANCHO: y = RND * ALTO * .5
        PSET (x, y), _RGBA32(255, 255, 240, 60 + RND * 160)
    NEXT
    FOR i = 8 TO 1 STEP -1
        Disco 880, 120, 26 + i * 6, _RGBA32(255, 250, 220, 8)
    NEXT
    Disco 880, 120, 26, _RGB32(245, 240, 215)
    Disco 872, 112, 5, _RGB32(225, 220, 195): Disco 890, 128, 4, _RGB32(228, 222, 198)
    ' Cordillera
    FOR x = 0 TO ANCHO - 1
        h = 430 - 70 * ABS(SIN(x * .0061 + .4)) - 35 * ABS(SIN(x * .017 + 1.3)) - 12 * SIN(x * .051)
        LINE (x, h)-(x, ALTO), _RGB32(48, 42, 78)
        IF h < 380 THEN LINE (x, h)-(x, h + (380 - h) * .45), _RGB32(200, 200, 225)
        h = 520 - 30 * ABS(SIN(x * .009 + 2)) - 10 * SIN(x * .03)
        LINE (x, h)-(x, ALTO), _RGB32(34, 30, 52)
    NEXT
    ' Tanques de la bodega, en sombra
    FOR i = 0 TO 2
        x = 230 + i * 250
        LINE (x, 300 + i * 20)-(x + 120, ALTO), _RGBA32(25, 22, 38, 200), BF
        Ovalo x + 60, 300 + i * 20, 60, 12, _RGBA32(30, 27, 45, 220)
        FOR y = 330 + i * 20 TO ALTO STEP 40
            LINE (x, y)-(x + 120, y + 1), _RGBA32(60, 55, 80, 90), BF
        NEXT
    NEXT
    _DEST lienzo
END SUB

SUB ArmarTablero
    ' Lo que no se mueve en todo el nivel: postes, escaleras, tirantes, la acequia
    DIM i AS INTEGER, k AS INTEGER, x AS SINGLE
    _DEST tablero
    _PUTIMAGE , fondo, tablero
    ' Postes del andamio
    FOR i = 1 TO 5
        FOR k = 0 TO 1
            IF k = 0 THEN x = fX1(i) + 6 ELSE x = fX2(i) - 6
            IF x > fX1(i - 1) AND x < fX2(i - 1) THEN
                LINE (x - 2, PisoY(i, x) + 10)-(x + 2, PisoY(i - 1, x)), _RGB32(95, 95, 110), BF
                LINE (x - 1, PisoY(i, x) + 10)-(x - 1, PisoY(i - 1, x)), _RGB32(150, 150, 165)
            END IF
        NEXT
    NEXT
    FOR k = 0 TO nEsc - 1: DibujarEscalera k: NEXT
    FOR i = 0 TO META: DibujarViga i: NEXT
    ' Barandas de la plataforma de la campana
    FOR x = fX1(META) + 6 TO fX2(META) - 6 STEP 30
        LINE (x, fYc(META) - 22)-(x + 2, fYc(META)), _RGB32(150, 100, 55), BF
    NEXT
    LINE (fX1(META) + 6, fYc(META) - 24)-(fX2(META) - 4, fYc(META) - 21), _RGB32(170, 115, 65), BF
    ' Damajuanas de reserva, atras del chivo
    DibujarDam 34, PisoY(5, 34) - R_DAM, 1.2, 0
    DibujarDam 58, PisoY(5, 58) - R_DAM, .3, 0
    DibujarDam 46, PisoY(5, 46) - R_DAM * 3 + 2, 2.1, 0
    ' Bordo de la acequia
    LINE (0, PisoY(0, 70) + 10)-(70, ALTO), _RGB32(60, 42, 30), BF
    _DEST lienzo
END SUB

SUB DibujarViga (i AS INTEGER)
    DIM x AS SINGLE, y AS SINGLE
    FOR x = fX1(i) TO fX2(i)
        y = PisoY(i, x)
        LINE (x, y)-(x, y + 11), _RGB32(150, 96, 52)
        PSET (x, y), _RGB32(215, 160, 98): PSET (x, y + 1), _RGB32(188, 128, 72)
        LINE (x, y + 9)-(x, y + 11), _RGB32(84, 50, 26)
        IF (INT(x) + i * 13) MOD 41 < 3 THEN PSET (x, y + 4 + (INT(x / 41) MOD 4)), _RGB32(110, 68, 34)
    NEXT
    FOR x = fX1(i) + 22 TO fX2(i) - 12 STEP 72 ' grampas de hierro
        y = PisoY(i, x)
        LINE (x - 5, y + 1)-(x + 5, y + 10), _RGB32(70, 70, 82), BF
        PSET (x - 3, y + 4), _RGB32(190, 190, 200): PSET (x + 3, y + 7), _RGB32(190, 190, 200)
    NEXT
END SUB

SUB DibujarEscalera (k AS INTEGER)
    DIM x AS SINGLE, yt AS SINGLE, yb AS SINGLE, y AS SINGLE, madera AS _UNSIGNED LONG, osc AS _UNSIGNED LONG
    x = escX(k): yt = PisoY(escDe(k) + 1, x): yb = PisoY(escDe(k), x)
    madera = _RGB32(196, 150, 92): osc = _RGB32(120, 84, 46)
    IF escRota(k) THEN madera = _RGB32(150, 115, 75): osc = _RGB32(95, 68, 40)
    FOR y = yt TO yb
        IF escRota(k) = 0 OR y < yt + 26 OR y > yb - 24 THEN
            PSET (x - 9, y), osc: PSET (x - 8, y), madera
            PSET (x + 8, y), madera: PSET (x + 9, y), osc
        END IF
    NEXT
    FOR y = yb - 8 TO yt + 2 STEP -11
        IF escRota(k) = 0 OR y < yt + 26 OR y > yb - 24 THEN
            LINE (x - 8, y)-(x + 8, y + 1), madera, BF
            LINE (x - 8, y + 2)-(x + 8, y + 2), osc
        END IF
    NEXT
    IF escRota(k) THEN ' astillas donde se rompio
        LINE (x - 9, yt + 26)-(x - 6, yt + 31), madera: LINE (x + 9, yt + 26)-(x + 7, yt + 30), madera
        LINE (x - 9, yb - 24)-(x - 7, yb - 29), madera: LINE (x + 9, yb - 24)-(x + 6, yb - 28), madera
    END IF
END SUB

SUB DibujarDam (x AS SINGLE, y AS SINGLE, ang AS SINGLE, loca AS INTEGER)
    ' Damajuana: vidrio verde (o tinto) forrado de mimbre, con el pico que gira al rodar
    DIM k AS INTEGER, a AS SINGLE, vidrio AS _UNSIGNED LONG, nx AS SINGLE, ny AS SINGLE
    IF loca THEN vidrio = _RGB32(140, 20, 45) ELSE vidrio = _RGB32(40, 135, 70)
    nx = x + COS(ang) * (R_DAM + 1): ny = y + SIN(ang) * (R_DAM + 1)
    Disco nx, ny, 4, vidrio: Disco nx + COS(ang) * 3, ny + SIN(ang) * 3, 2.5, _RGB32(210, 180, 130)
    Disco x, y, R_DAM, vidrio
    FOR k = 0 TO 3
        a = ang + k * .7854
        LINE (x + COS(a) * (R_DAM - 1), y + SIN(a) * (R_DAM - 1))-(x - COS(a) * (R_DAM - 1), y - SIN(a) * (R_DAM - 1)), _RGBA32(215, 175, 110, 190)
    NEXT
    CIRCLE (x, y), R_DAM, _RGB32(125, 88, 48)
    CIRCLE (x, y), R_DAM * .55, _RGBA32(215, 175, 110, 150)
    Disco x - 4, y - 5, 2.5, _RGBA32(255, 255, 255, 140)
END SUB

SUB DibujarAvispa (x AS SINGLE, y AS SINGLE, d AS INTEGER)
    DIM aleteo AS SINGLE
    aleteo = ABS(SIN(tJuego * 38 + x)) * 4
    Ovalo x - d * 2, y - 6 - aleteo, 5, 3, _RGBA32(230, 240, 255, 150)
    Ovalo x + d * 2, y - 5 - aleteo * .7, 4, 2, _RGBA32(230, 240, 255, 130)
    Ovalo x, y, 9, 5, _RGB32(250, 205, 30)
    LINE (x - 2, y - 5)-(x - 1, y + 5), _RGB32(30, 25, 20), BF
    LINE (x + 2 - d * 4, y - 4)-(x + 3 - d * 4, y + 4), _RGB32(30, 25, 20), BF
    Disco x + d * 9, y - 1, 3.5, _RGB32(30, 25, 20)
    LINE (x - d * 9, y)-(x - d * 13, y + 1), _RGB32(30, 25, 20)
    PSET (x + d * 10, y - 2), _RGB32(255, 80, 60)
END SUB

SUB DibujarRacimo (x AS SINGLE, y AS SINGLE)
    DIM i AS INTEGER, j AS INTEGER, uva AS _UNSIGNED LONG
    uva = _RGB32(120, 45, 150)
    Ovalo x + 7, y - 12, 6, 3, _RGB32(70, 150, 60)
    LINE (x, y - 14)-(x, y - 9), _RGB32(110, 80, 40)
    FOR j = 0 TO 2
        FOR i = 0 TO 2 - j
            Disco x - (2 - j) * 4 + i * 8, y - 5 + j * 7, 4.2, uva
            PSET (x - (2 - j) * 4 + i * 8 - 1, y - 6 + j * 7), _RGBA32(255, 255, 255, 150)
        NEXT
    NEXT
END SUB

SUB DibujarEscobaEn (hx AS SINGLE, hy AS SINGLE, a AS SINGLE, m AS INTEGER, col AS _UNSIGNED LONG)
    ' Escoba desde la mano (hx, hy), con el angulo a (0 = hacia adelante, 1.5 = para arriba)
    DIM tx AS SINGLE, ty AS SINGLE, k AS INTEGER, b AS SINGLE
    tx = hx + m * COS(a) * 22: ty = hy - SIN(a) * 22
    Grueso hx, hy, tx, ty, _RGB32(150, 100, 50)
    FOR k = -4 TO 4
        b = a + k * .09
        LINE (tx, ty)-(tx + m * COS(b) * 13, ty - SIN(b) * 13), col
    NEXT
END SUB

SUB DibujarItems
    DIM i AS INTEGER, y AS SINGLE, f AS SINGLE
    FOR i = 0 TO MAXI
        IF iAct(i) THEN
            f = SIN(tJuego * 3 + i) * 2
            y = PisoY(iPiso(i), iX(i)) - 16 + f
            IF iTipo(i) = 1 THEN
                Disco iX(i), y, 16, _RGBA32(255, 220, 120, 40 + 30 * SIN(tJuego * 5))
                DibujarEscobaEn iX(i) + 8, y + 9, 2.3, 1, _RGB32(230, 200, 110)
            ELSE
                DibujarRacimo iX(i), y
            END IF
        END IF
    NEXT
END SUB

SUB DibujarChivo
    DIM x AS SINGLE, y AS SINGLE, patada AS INTEGER, cab AS SINGLE, pelo AS _UNSIGNED LONG, pata AS _UNSIGNED LONG
    x = CHIVO_X: y = PisoY(5, x)
    patada = (tJuego - chivoPatada < .35)
    cab = SIN(tJuego * 3) * 1.5
    pelo = _RGB32(228, 222, 210): pata = _RGB32(90, 80, 70)
    ' patas
    Grueso x + 9, y - 12, x + 10, y - 1, pata
    Grueso x + 4, y - 12, x + 4, y - 1, pata
    IF patada THEN
        Grueso x - 8, y - 14, x - 22, y - 9, pata: Grueso x - 12, y - 13, x - 24, y - 12, pata
    ELSE
        Grueso x - 8, y - 12, x - 9, y - 1, pata: Grueso x - 13, y - 12, x - 14, y - 1, pata
    END IF
    ' cuerpo y cola
    Ovalo x, y - 20, 18, 10, pelo
    Ovalo x - 2, y - 15, 14, 4, _RGB32(205, 198, 186)
    Grueso x - 17, y - 24, x - 21, y - 31, pelo
    ' cuello y cabeza
    Ovalo x + 15, y - 28, 6, 8, pelo
    Ovalo x + 20, y - 34 + cab, 7, 6, pelo
    Ovalo x + 26, y - 31 + cab, 5, 4, _RGB32(210, 200, 190)
    PSET (x + 21, y - 36 + cab), _RGB32(20, 20, 20): PSET (x + 22, y - 36 + cab), _RGB32(20, 20, 20)
    PSET (x + 29, y - 32 + cab), _RGB32(60, 40, 40)
    LINE (x + 23, y - 27 + cab)-(x + 25, y - 20 + cab), _RGB32(200, 195, 185) ' barba
    LINE (x + 24, y - 27 + cab)-(x + 26, y - 21 + cab), _RGB32(200, 195, 185)
    Grueso x + 16, y - 38 + cab, x + 11, y - 45 + cab, _RGB32(150, 130, 100) ' cuernos
    Grueso x + 11, y - 45 + cab, x + 6, y - 43 + cab, _RGB32(150, 130, 100)
    LINE (x + 15, y - 35 + cab)-(x + 9, y - 33 + cab), pelo ' oreja
    LINE (x + 15, y - 34 + cab)-(x + 9, y - 32 + cab), pelo
END SUB

SUB DibujarCampana
    DIM px AS SINGLE, py AS SINGLE, a AS SINGLE, f AS SINGLE, w AS SINGLE, cx AS SINGLE, cy AS SINGLE, s AS SINGLE, c AS SINGLE
    px = CAMPANA_X: py = fYc(META) - 56
    LINE (px - 22, py - 4)-(px - 19, fYc(META)), _RGB32(110, 70, 40), BF
    LINE (px + 19, py - 4)-(px + 22, fYc(META)), _RGB32(110, 70, 40), BF
    LINE (px - 24, py - 6)-(px + 24, py - 2), _RGB32(130, 85, 50), BF
    IF fase = 3 THEN a = SIN((tJuego - campanaDesde) * 9) * .55 * EXP(-(tJuego - campanaDesde) * .5) ELSE a = 0
    s = SIN(a): c = COS(a)
    FOR f = 0 TO 1 STEP .03
        w = 5 + 10 * f * f
        cx = px - s * (2 + f * 22): cy = py + c * (2 + f * 22)
        LINE (cx - c * w, cy - s * w)-(cx + c * w, cy + s * w), _RGB32(200 + 50 * (1 - f), 160 + 40 * (1 - f), 40)
    NEXT
    Disco px - s * 27, py + c * 27, 3, _RGB32(120, 90, 30)
    Disco px - s * 9 - c * 4, py + c * 9 - s * 4, 2, _RGBA32(255, 255, 220, 180)
    IF fase <> 3 THEN Disco px, py + 14, 22 + 3 * SIN(tJuego * 4), _RGBA32(255, 220, 100, 22)
END SUB

SUB DibujarJugador
    DIM x AS SINGLE, y AS SINGLE, m AS INTEGER, sw AS SINGLE, a AS SINGLE, t AS SINGLE, k AS INTEGER
    DIM piel AS _UNSIGNED LONG, camisa AS _UNSIGNED LONG, jean AS _UNSIGNED LONG, paja AS _UNSIGNED LONG
    x = jX: y = jY: m = jMira
    piel = _RGB32(230, 185, 145): camisa = _RGB32(200, 60, 50): jean = _RGB32(50, 80, 140): paja = _RGB32(225, 195, 110)
    IF fase = 2 THEN ' tirado, con estrellitas
        t = tJuego - faseDesde
        LINE (x - 14, y - 6)-(x + 2, y - 1), jean, BF
        LINE (x + 2, y - 8)-(x + 12, y - 1), camisa, BF
        Disco x + 16, y - 5, 5, piel
        LINE (x + 14, y - 14)-(x + 30, y - 12), paja, BF
        FOR k = 0 TO 2
            a = t * 5 + k * 2.09
            Disco x + 10 + COS(a) * 14, y - 20 + SIN(a) * 4, 2.5, _RGB32(255, 240, 120)
        NEXT
        EXIT SUB
    END IF
    IF jEst = TREPANDO THEN ' de espaldas
        sw = SIN(jPaso)
        Grueso x - 3, y - 12, x - 4, y - 1 + sw * 3, jean
        Grueso x + 3, y - 12, x + 3, y - 1 - sw * 3, jean
        LINE (x - 6, y - 24)-(x + 6, y - 12), camisa, BF
        Grueso x - 6, y - 22, x - 9, y - 31 + sw * 4, camisa
        Grueso x + 6, y - 22, x + 8, y - 31 - sw * 4, camisa
        Disco x, y - 28, 5, _RGB32(90, 60, 40)
        LINE (x - 11, y - 33)-(x + 11, y - 31), paja, BF
        LINE (x - 6, y - 39)-(x + 6, y - 33), paja, BF
        LINE (x - 6, y - 35)-(x + 6, y - 34), _RGB32(150, 40, 40), BF
        EXIT SUB
    END IF
    IF jEst = AIRE THEN
        sw = .8
    ELSEIF cIzq OR cDer THEN
        sw = SIN(jPaso)
    ELSE
        sw = 0
    END IF
    Grueso x - 1, y - 12, x - 1 + sw * 5, y - 2, jean
    Grueso x + 1, y - 12, x + 1 - sw * 5, y - 2, jean
    LINE (x - 2 + sw * 5 - 2, y - 2)-(x - 2 + sw * 5 + m * 4, y), _RGB32(70, 45, 30), BF
    LINE (x - sw * 5 - 2, y - 2)-(x - sw * 5 + m * 4, y), _RGB32(70, 45, 30), BF
    LINE (x - 6, y - 24)-(x + 6, y - 12), camisa, BF
    LINE (x - 6, y - 18)-(x + 6, y - 18), _RGB32(150, 40, 35)
    LINE (x - 6, y - 13)-(x + 6, y - 12), _RGB32(80, 55, 30), BF ' cinto
    Disco x + m, y - 28, 5, piel
    PSET (x + m * 4, y - 29), _RGB32(30, 20, 15)
    LINE (x + m * 2, y - 25)-(x + m * 5, y - 25), _RGB32(80, 50, 30) ' bigote
    LINE (x - 11 + m, y - 33)-(x + 11 + m, y - 31), paja, BF
    LINE (x - 6 + m, y - 39)-(x + 6 + m, y - 33), paja, BF
    LINE (x - 6 + m, y - 35)-(x + 6 + m, y - 34), _RGB32(150, 40, 40), BF
    IF escobaHasta > tJuego THEN
        a = .55 + SIN(tJuego * 14) * .95 ' barre de abajo hacia arriba
        IF escobaHasta - tJuego > 2 OR INT(tJuego * 8) MOD 2 = 0 THEN
            DibujarEscobaEn x + m * 5, y - 18, a, m, _RGB32(240, 205, 110)
        END IF
    ELSE
        Grueso x + m * 2, y - 22, x + m * 6 - sw * 3, y - 14, camisa
        Disco x + m * 6 - sw * 3, y - 13, 2, piel
    END IF
END SUB

SUB DibujarAcequia
    DIM x AS INTEGER, y0 AS SINGLE
    y0 = ALTO - 22
    LINE (0, y0)-(66, ALTO), _RGB32(40, 90, 150), BF
    FOR x = 0 TO 66 STEP 2
        PSET (x, y0 + 2 + SIN(x * .3 + tJuego * 4) * 1.5), _RGB32(150, 200, 255)
        PSET (x, y0 + 10 + SIN(x * .25 - tJuego * 3) * 1.5), _RGBA32(150, 200, 255, 120)
    NEXT
END SUB

SUB DibujarEfectos
    DIM i AS INTEGER, a AS SINGLE
    FOR i = 0 TO MAXP
        IF pVida(i) > 0 THEN
            a = pVida(i) / 1.1: IF a > 1 THEN a = 1
            Disco pX(i), pY(i), pTam(i), _RGBA32(_RED32(pCol(i)), _GREEN32(pCol(i)), _BLUE32(pCol(i)), 255 * a)
        END IF
    NEXT
    FOR i = 0 TO MAXT
        IF tVida(i) > 0 THEN
            a = tVida(i) / 1.4
            _FONT fChica
            Texto tX(i) - AnchoTexto(tTxt(i), fChica) / 2, tY(i), tTxt(i), fChica, _RGBA32(_RED32(tCol(i)), _GREEN32(tCol(i)), _BLUE32(tCol(i)), 255 * a), 0
        END IF
    NEXT
END SUB

FUNCTION AnchoTexto! (t AS STRING, f AS LONG)
    _FONT f
    AnchoTexto! = _PRINTWIDTH(Ac$(t))
END FUNCTION

SUB DibujarHUD
    DIM i AS INTEGER, col AS _UNSIGNED LONG, rec AS LONG
    LINE (0, 0)-(ANCHO - 1, 50), _RGBA32(0, 0, 0, 150), BF
    Texto 16, 4, "PUNTOS", fChica, _RGB32(170, 190, 220), 0
    Texto 16, 21, LTRIM$(STR$(puntos)), fMedia, _RGB32(255, 255, 255), 0
    rec = recPuntos(1): IF puntos > rec THEN rec = puntos
    Texto 190, 4, "RÉCORD", fChica, _RGB32(170, 190, 220), 0
    Texto 190, 21, LTRIM$(STR$(rec)), fMedia, _RGB32(255, 215, 90), 0
    Texto 650, 4, "NIVEL " + LTRIM$(STR$(nivel)), fChica, _RGB32(170, 190, 220), 0
    FOR i = 1 TO vidas - 1 ' sombreritos: las vidas que quedan ademas de la que se juega
        IF i <= 6 THEN
            LINE (650 + (i - 1) * 26, 38)-(672 + (i - 1) * 26, 40), _RGB32(225, 195, 110), BF
            LINE (655 + (i - 1) * 26, 31)-(667 + (i - 1) * 26, 37), _RGB32(225, 195, 110), BF
            LINE (655 + (i - 1) * 26, 34)-(667 + (i - 1) * 26, 35), _RGB32(150, 40, 40), BF
        END IF
    NEXT
    col = _RGB32(255, 255, 255)
    IF bonus <= 1000 AND INT(tJuego * 3) MOD 2 = 0 THEN col = _RGB32(255, 90, 80)
    LINE (850, 6)-(1008, 44), _RGB32(255, 215, 90), B
    Texto 862, 4, "BONUS", fChica, _RGB32(255, 215, 90), 0
    Texto 862, 21, LTRIM$(STR$(bonus)), fMedia, col, 0
    IF escobaHasta > tJuego THEN
        Texto 380, 14, "ESCOBA " + LTRIM$(STR$(INT(escobaHasta - tJuego + .99))), fChica, _RGB32(255, 220, 120), 0
    END IF
END SUB

SUB Cartel (alturaCartel AS INTEGER)
    LINE (0, ALTO / 2 - alturaCartel / 2)-(ANCHO, ALTO / 2 + alturaCartel / 2), _RGBA32(0, 0, 0, 180), BF
END SUB

SUB Dibujar (modo AS INTEGER)
    DIM i AS INTEGER, ox2 AS SINGLE, oy2 AS SINGLE, t AS SINGLE, y AS SINGLE
    _DEST lienzo
    _DONTBLEND lienzo
    _PUTIMAGE , tablero, lienzo
    _BLEND lienzo
    _PRINTMODE _KEEPBACKGROUND
    DibujarAcequia
    DibujarCampana
    DibujarItems
    DibujarChivo
    FOR i = 0 TO MAXB
        IF bAct(i) THEN DibujarDam bX(i), bY(i), bAng(i), bLoca(i)
    NEXT
    FOR i = 0 TO MAXA
        IF aAct(i) THEN DibujarAvispa aX(i), aY(i), aDir(i)
    NEXT
    DibujarJugador
    DibujarEfectos
    DibujarHUD

    SELECT CASE modo
        CASE 0
            IF NOT (modoCaptura AND ahora > 2.5) THEN
                Cartel 470
                y = ALTO / 2 - 225
                Texto 0, y, "ANDAMIO", fGrande, HSV~&(30 + 15 * SIN(ahora * 2), .55, 1), -1
                Texto 0, y + 90, "Subí hasta la campana sin que te pise una damajuana", fMedia, _RGB32(255, 255, 255), -1
                Texto 0, y + 128, "ENTER para jugar   ·   ESC para salir", fChica, _RGB32(255, 230, 150), -1
                Texto 0, y + 154, "Flechas o WASD caminar y trepar · ESPACIO saltar · P pausa · M sonido · A acerca de", fChica, _RGB32(180, 200, 230), -1
                DibujarDam 250, y + 200, ahora * 3, 0: Texto 272, y + 190, "salteala: 100 (dos de un salto: 300)", fChica, _RGB32(220, 220, 220), 0
                DibujarEscobaEn 600, y + 210, 2.3, 1, _RGB32(230, 200, 110): Texto 630, y + 190, "escoba: rompe todo, no trepa", fChica, _RGB32(220, 220, 220), 0
                DibujarRacimo 250, y + 236: Texto 272, y + 222, "racimo: puntos", fChica, _RGB32(220, 220, 220), 0
                DibujarDam 604, y + 230, ahora * 3, -1: Texto 630, y + 222, "tinto y avispas: más adelante", fChica, _RGB32(220, 220, 220), 0
                Texto 0, y + 260, "MEJORES PUNTAJES", fChica, _RGB32(255, 215, 90), -1
                FOR i = 1 TO 5
                    IF recPuntos(i) > 0 THEN
                        Texto 0, y + 262 + i * 24, LTRIM$(STR$(i)) + ". " + recNombre(i) + "  " + LTRIM$(STR$(recPuntos(i))), fChica, _RGB32(230, 230, 230), -1
                    ELSEIF i = 1 THEN
                        Texto 0, y + 286, "(todavía ninguno: sé el primero)", fChica, _RGB32(150, 150, 150), -1
                    END IF
                NEXT
            END IF
        CASE 5
            Cartel 470: Cartel 470 ' (dos capas: se lee mejor sobre el fondo)
            Texto 0, ALTO / 2 - 215, "ACERCA DE ANDAMIO", fMedia, _RGB32(255, 215, 90), -1
            Texto 0, ALTO / 2 - 165, "Versión " + VERSION_JUEGO, fChica, _RGB32(255, 255, 255), -1
            Texto 0, ALTO / 2 - 120, "Juego original de Carlos Mammoli", fMedia, _RGB32(255, 255, 255), -1
            Texto 0, ALTO / 2 - 75, "(c) 2026 Carlos Mammoli · MG Digital", fChica, _RGB32(220, 220, 220), -1
            Texto 0, ALTO / 2 - 48, "Licencia MIT · el código fuente viene con el juego", fChica, _RGB32(220, 220, 220), -1
            Texto 0, ALTO / 2 - 4, "Hecho en BASIC con QB64-PE", fChica, _RGB32(180, 200, 230), -1
            Texto 0, ALTO / 2 + 22, "Tipografía DejaVu Sans Bold", fChica, _RGB32(180, 200, 230), -1
            Texto 0, ALTO / 2 + 68, "Más programas y el repositorio APT:  mammoli.ar/apt", fChica, _RGB32(150, 255, 170), -1
            Texto 0, ALTO / 2 + 100, "Tus récords se guardan en tu carpeta personal", fChica, _RGB32(150, 150, 150), -1
            Texto 0, ALTO / 2 + 188, "Apretá cualquier tecla para volver", fChica, _RGBA32(255, 255, 255, 160 + 90 * SIN(ahora * 3)), -1
        CASE 2
            Cartel 120
            Texto 0, ALTO / 2 - 40, "PAUSA", fGrande, _RGB32(255, 255, 255), -1
        CASE 3
            Cartel 200
            Texto 0, ALTO / 2 - 85, "FIN DEL JUEGO", fGrande, _RGB32(255, 90, 80), -1
            Texto 0, ALTO / 2 + 5, "Puntos: " + LTRIM$(STR$(puntos)) + "   ·   Nivel " + LTRIM$(STR$(nivel)), fMedia, _RGB32(255, 255, 255), -1
            Texto 0, ALTO / 2 + 50, "ENTER para volver al título", fChica, _RGB32(180, 200, 230), -1
        CASE 4
            Cartel 220
            Texto 0, ALTO / 2 - 95, "¡NUEVO RÉCORD! Puesto " + LTRIM$(STR$(puesto)), fMedia, _RGB32(255, 215, 90), -1
            Texto 0, ALTO / 2 - 45, "Escribí tu nombre y apretá ENTER", fChica, _RGB32(220, 220, 220), -1
            Texto 0, ALTO / 2, nombre + MID$("_ ", (INT(ahora * 3) MOD 2) + 1, 1), fGrande, _RGB32(255, 255, 255), -1
    END SELECT

    IF (modo = 1 OR modo = 2) OR (modo = 0 AND modoCaptura AND ahora > 2.5) THEN
        IF fase = 0 THEN
            t = tJuego - faseDesde
            Texto 0, ALTO / 2 - 90, "NIVEL " + LTRIM$(STR$(nivel)), fGrande, _RGBA32(255, 255, 255, 230 * (1 - t / 2)), -1
            Texto 0, ALTO / 2, "¡A TREPAR!", fMedia, _RGB32(255, 230, 90), -1
            IF avisoNuevo <> "" THEN Texto 0, ALTO / 2 + 40, avisoNuevo, fChica, _RGB32(255, 160, 120), -1
        ELSEIF fase = 3 THEN
            Texto 0, ALTO / 2 - 60, "¡CAMPANA!", fGrande, _RGB32(255, 230, 120), -1
        END IF
    END IF
    IF destello > 0 THEN LINE (0, 0)-(ANCHO - 1, ALTO - 1), _RGBA32(255, 255, 255, 255 * destello), BF

    _DEST 0
    CLS , _RGB32(0, 0, 0)
    ox2 = (RND - .5) * 2 * sacudida: oy2 = (RND - .5) * 2 * sacudida
    _PUTIMAGE (ox2, oy2), lienzo
    _DISPLAY
END SUB

' ----------------------------------------- Records -----------------------------------------
SUB CargarRecords
    DIM f AS INTEGER, i AS INTEGER, l AS STRING, p AS INTEGER
    FOR i = 1 TO 5: recNombre(i) = "": recPuntos(i) = 0: NEXT
    IF NOT _FILEEXISTS(rutaRecords) THEN EXIT SUB
    f = FREEFILE
    OPEN rutaRecords FOR INPUT AS #f
    i = 0
    DO WHILE NOT EOF(f) AND i < 5
        LINE INPUT #f, l
        p = INSTR(l, ",")
        IF p > 0 THEN i = i + 1: recNombre(i) = LEFT$(l, p - 1): recPuntos(i) = VAL(MID$(l, p + 1))
    LOOP
    CLOSE #f
END SUB

SUB GuardarRecords
    DIM f AS INTEGER, i AS INTEGER
    f = FREEFILE
    OPEN rutaRecords FOR OUTPUT AS #f
    FOR i = 1 TO 5
        IF recPuntos(i) > 0 THEN PRINT #f, recNombre(i) + "," + LTRIM$(STR$(recPuntos(i)))
    NEXT
    CLOSE #f
END SUB

FUNCTION PuestoRecord% (p AS LONG)
    DIM i AS INTEGER
    IF p <= 0 THEN EXIT FUNCTION
    FOR i = 1 TO 5
        IF p > recPuntos(i) THEN PuestoRecord% = i: EXIT FUNCTION
    NEXT
END FUNCTION

SUB InsertarRecord (lugar AS INTEGER)
    DIM i AS INTEGER
    FOR i = 5 TO lugar + 1 STEP -1
        recNombre(i) = recNombre(i - 1): recPuntos(i) = recPuntos(i - 1)
    NEXT
    recNombre(lugar) = "": recPuntos(lugar) = puntos
END SUB

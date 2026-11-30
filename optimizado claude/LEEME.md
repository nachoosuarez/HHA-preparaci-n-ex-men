---
title: HHA — planilla de eventos extremos y scripts Octave (versión ordenada)
tags: [HHA, FING, examen, octave, excel]
source: armado a partir de 24 exámenes resueltos (2018 jul – 2026 feb, rama claude/resueltos-hha) + planillas y scripts originales
---

# HHA — qué usar en el examen

Esta carpeta tiene **una planilla** (eventos extremos) y **6 scripts de Octave**
(FGV, alcantarilla, bombas). Cada script resuelve **un tipo de problema** y no
depende de otros archivos: lo abrís, editás el bloque `EDITAR ACA` y corrés.

```
optimizado claude/
├─ LEEME.md                  este archivo
├─ EventosExtremos_HHA.xlsx  hidrología: tc, Racional, NRCS, Tr, hietograma observado, Horton
└─ octave/
   ├─ FGV_trapezoidal.m      canal trapezoidal + compuerta, Q dato
   ├─ FGV_rectangular.m      canal rectangular + compuerta, Q dato (fórmulas cerradas)
   ├─ FGV_dos_lagos.m        canal entre dos lagos, Q INCÓGNITA
   ├─ FGV_circular.m         colector circular a superficie libre
   ├─ Alcantarilla.m         alcantarilla llena, tipo 1 / tipo 2
   └─ Bombas.m               punto de funcionamiento, potencia, NPSH (sola/serie/paralelo)
```

---

## 1. Te piden X → abrí Y

Las frecuencias salen de los 24 exámenes resueltos (93 ejercicios). Se contaron
por palabras clave, así que son aproximadas, pero alcanzan para saber qué se
repite.

### Eventos extremos (45 ejercicios) → `EventosExtremos_HHA.xlsx`

| Te piden | Hoja | Dónde está el resultado | Frecuencia |
|---|---|---|---|
| **Período de retorno** de una lluvia o de un caudal | 5 TR INVERSO (o 6) | 5: B23, B33 · 6: columna S | **31/45** |
| **Caudal máximo NRCS** (hidrograma) | 3 NRCS | B37 (Q), B38 (t) | 26/45 |
| **Tiempo de concentración** | 1 CUENCA | B37 (h), D37 (min) | 26/45 |
| **Caudal máximo Racional** | 2 RACIONAL | B16 | 19/45 |
| Delimitar la cuenca en la carta | a mano | el área va a 1 CUENCA B5 | 18/45 |
| **Hietograma observado**: Pe, volumen, C, Q del evento | 6 OBSERVADO | B44-B46, B54, B60-B63 | 16/45 |
| Humedad antecedente (AMC I / III) | 1 CUENCA / 6 | 1: B27-B32 · 6: B5-B9 | 13/45 |
| Volumen escurrido de la tormenta de diseño | 3 NRCS | B26 (mm), B28 (m³) | frecuente |
| Hidrograma unitario (Tp, Tb, qp) | 3 NRCS | B31-B33 | frecuente |
| Qué caudal adoptás y por qué | 4 ADOPTAR | B10, D10 | frecuente |
| Horton: encharcamiento y volúmenes | 7 HORTON | B38-B40 | 4/45 |

### FGV → `FGV_*.m`

| Situación | Script | Frecuencia del tema |
|---|---|---|
| Canal **trapezoidal** con compuerta, Q dato | `FGV_trapezoidal.m` | trapezoidal 16 |
| Canal **rectangular** con compuerta, Q dato | `FGV_rectangular.m` (o el trapezoidal con m = 0) | rectangular 9 |
| Canal **entre dos lagos**, piden Q | `FGV_dos_lagos.m` | 11 |
| **Colector circular** a superficie libre | `FGV_circular.m` | pocos |
| Resalto / conjugados | lo dan el trapezoidal y el rectangular | **20** |
| Caída libre al final del canal | `CONTROL = 'caida'` | 8 |
| Salida a un lago | `CONTROL = 'lago'` | — |
| Escalón / relleno / estrechamiento sin compuerta | funciones `Esp`, `alterno`, `Mom` y `conjugado` del bloque CALCULOS SUELTOS | 7 |

**Cómo elegir:** si **Q es dato**, usás trapezoidal o rectangular. Si **Q es
incógnita** y te dan dos niveles, usás dos lagos. Si la sección es circular y no
va llena, usás circular. Si va llena y hay nivel aguas arriba, es alcantarilla.

### Alcantarilla → `Alcantarilla.m` (8 ejercicios)

- `MODO = 'Q'`: te dan el caudal y piden el tirante aguas arriba y1.
- `MODO = 'y1'`: te dan el nivel (evento extremo) y piden qué Q pasa.

### Bombas → `Bombas.m` (un ejercicio por examen)

| Te piden | Qué tocar en EDITAR ACA | Frecuencia |
|---|---|---|
| **NPSH disponible vs requerido** / ¿cavita? | nada extra: sale siempre | **23** |
| **Potencia consumida** | nada extra | **23** |
| **Punto de funcionamiento** | nada extra | 16 |
| Dos bombas en **paralelo** | `CONFIG = 'paralelo'`, `NB = 2` | 9 |
| Lecturas de **manómetro** → Q de cada bomba | `MANOMETROS = [pA pB]`, `D_MAN` | 7 |
| Qué **kv** de válvula da un Q dado | `Q_OBJETIVO`, `INCOGNITA = 'kv'` | 5 |
| Cota máxima de descarga / mínima de succión | `INCOGNITA = 'z2'` / `'z1'`, o `margen_cavitacion` | — |
| Bombas en **serie** | `CONFIG = 'serie'` | 3 |

---

## 2. Cómo correr los scripts

1. Abrí el `.m` en Octave (o en VS Code con la extensión de Octave).
2. Editá **solo** el bloque `%% ===== EDITAR ACA =====`. Cada variable trae su
   comentario con unidades.
3. Corré con **F5**, o escribí el nombre del script en la consola, parado en la
   carpeta `octave/`.
4. En la consola sale el bloque **RESULTADOS A ENTREGAR**: es lo que va a la
   hoja de examen. Después se abre el gráfico.
5. Para guardar el gráfico, poné `GUARDAR_PNG = 'nombre.png'`.
6. Al final de cada script está el bloque **CALCULOS SUELTOS**, comentado. Las
   funciones quedan cargadas después de correr el script, así que podés usarlas
   desde la consola para algún caso raro (un conjugado suelto, un alterno, la
   semejanza de bombas).

Los encabezados de cada `.m` repiten lo mismo con más detalle: CUANDO USAR,
QUE TE DA, NO USAR / NO CUBRE y las fórmulas.

**Ojo con g.** Las resoluciones oficiales mezclan 9,8 y 9,81. Poné la g que usa
la letra o el formulómetro. En el FGV de 2020 dic, pasar de 9,81 a 9,8 movió la
posición del resalto de 30,19 a 30,37 m (oficial 30,14). No es un error del
script.

Probado en **Octave 5.2** (`C:\Octave\Octave-5.2.0`). Los scripts no tienen
tildes a propósito, por compatibilidad con Octave 5.2. Las pruebas se corrieron
con el toolkit `gnuplot`, que pinta mal los colores de la leyenda manual de
`Bombas.m`. Con el toolkit por defecto no lo probé.

---

## 3. La planilla `EventosExtremos_HHA.xlsx`

**Colores:** amarillo es dato de la letra (se edita), **verde es lo que se
entrega**, gris es cálculo intermedio (no tocar) y naranja es aviso o algo a
verificar.

| Hoja | Qué hace |
|---|---|
| 0 INICIO | Instrucciones, la tabla "qué te piden → dónde está" y las trampas |
| 1 CUENCA | Datos de la cuenca, tc (Kirpich), C y NC ponderados, AMC, lluvia de diseño. La fila 38 dice qué método corresponde según tc |
| 2 RACIONAL | Q = C·i·A/360 (A en ha). Vale para tc < 1 h |
| 3 NRCS | Bloque alterno de 12 bloques con Δt = tc/7, Pe por bloque con piso `MAX(0;…)`, HU triangular SCS, convolución, Qmax y t |
| 4 ADOPTAR | Criterio según tc: < 20 min Racional, > 1 h NRCS, entre medio el mayor |
| 5 TR INVERSO | Tr de una lluvia o de un caudal: X = 10^((0,5786 − CT)/0,4312) y Tr = e^X/(e^X − 1) |
| 6 OBSERVADO | Hietograma registrado: Pe con NC (y AMC), volumen, C del evento, Q por convolución, Tr de cada duración. Bloques desde la fila 16 |
| 7 HORTON | Capacidad de infiltración, tiempo de encharcamiento, volumen infiltrado y escurrido |
| 8 TABLAS | NC por uso y suelo, y C del Racional, copiadas de la planilla 2025 |

**Trampas que ya costaron puntos** (también están en la hoja 0):

- Kirpich usa la pendiente del **cauce** (ΔH/L), no la pendiente media de la
  cuenca. La de la cuenca sirve para elegir C.
- La planilla original multiplicaba `tc × 1,15` en una celda escondida. Acá no,
  salvo que pongas el factor en 1 CUENCA B13.
- El registro de un pluviómetro es puntual: CA = 1 al calcularle el Tr.
- Sin `MAX(0;…)`, un bloque chico da Pe negativa. Acá está corregido.

**VERIFICAR:**
- El NC(III) y los umbrales de AMC están cargados como en el material del curso.
  Contrastalos con el formulómetro antes del examen.
- **Bug de la planilla original 2025:** en la hoja `EJ 2`, el piso de
  infiltración toma mal el Δt (celda A28). En la planilla nueva está corregido.
- **El Qmax de la planilla da entre 0,03 y 0,2 m³/s más** que en las
  resoluciones (por ejemplo, 43,63 contra 43,60). Es la discretización: las
  resoluciones usan otro paso. No es un error.

---

## 4. Notas por script

### `FGV_trapezoidal.m` / `FGV_rectangular.m`

- El control aguas abajo se elige con `CONTROL`: `'yn'` (canal largo), `'caida'` o
  `'lago'`.
- Te dice si la descarga es libre o ahogada, dónde queda el resalto, la fuerza
  sobre la compuerta, la potencia disipada, la abertura máxima para descarga
  libre y la abertura mínima por `TAU_MAX`.
- El gráfico tiene dos paneles, el perfil completo y el detalle de la compuerta y
  el resalto, porque una M1 de varios km aplasta todo lo demás.
- `FGV_rectangular.m` **se genera**: no lo edites a mano si vas a cambiar el
  motor. Se regenera con
  `CLAUDE TOOLS\scripts-python\gen_fgv_rectangular_hha.py`, que lee
  `gen_fgv_rectangular_hha_bloque.m`. Editar el bloque EDITAR ACA sí se puede.

### `FGV_dos_lagos.m`

- Entrada: E(y0) = hLA, sin pérdidas. Salida: y(L) = hLB, o yc si hLB < yc.
- Da Q máximo, el rango de hLB en que Q no depende de hLB (canal M) y el rango
  de hLB con resalto dentro del canal (canal S).
- Si te dan **cotas absolutas**, convertilas a tirantes sobre el fondo. La
  fórmula está en el encabezado.
- No encadena dos tramos de distinta pendiente.

### `FGV_circular.m`

- `CONTROL = 'caida'` o `'tirante'`. Da yc, yn (y el segundo yn cuando Q está
  entre Q lleno y Q máximo) y si el colector **entra en carga**.
- **No hay resuelto oficial con el que contrastarlo.** Los yc y yn se
  verificaron contra un cálculo independiente en Python, en 6 casos.

### `Alcantarilla.m`

- Cubre solo **tipo 1** (salida ahogada) y **tipo 2** (salida libre, tubo lleno).
  Tipos 3 a 6 no: el script avisa si y1/D < 1,5, pero no los resuelve.
- El script **asume alcantarilla larga** (tipo 2). La decisión entre larga y
  corta va con el ábaco del teórico (Fig. 3.2.5 / 3.2.6).
- h4 sale de `H4_DESDE`:
  - `'canal'`: yn del canal de aguas abajo.
  - `'dato'`: el nivel del lago, o el tirante que te dio **antes** un FGV del
    cauce. Ese flujo es típico: primero corrés el FGV para sacar h4, después la
    alcantarilla con `H4_DESDE = 'dato'`.
- Las celdas rectangulares usan **perímetro cerrado** (tubo lleno). Ver
  VERIFICAR abajo.

### `Bombas.m`

- **ORIGEN**:
  - `'tanque'` cuando el punto 1 es una superficie libre (v1 = 0).
  - `'manometro'` cuando te dan la lectura en la cañería de succión: ahí sí
    se suma vs²/2g.
  - **Error viejo:** los scripts originales sumaban vs²/2g también con tanque.
    Por eso 2020 dic da kv 66,60 acá contra ≈ 67,6 en el script viejo: la
    diferencia es exactamente un vs²/2g.
- **DESCARGA**:
  - `'tanque'` suma `K_SAL·vi²/2g`. Si la letra dice que "ki incluye todas las
    pérdidas", poné `K_SAL = 0`.
  - `'chorro'` sale a la atmósfera por la tobera `D_TOBERA` y suma vt²/2g.
- **Serie vs paralelo:** en serie se suman las H a igual Q; va cuando una bomba
  no llega al desnivel. En paralelo se suman los Q a igual H; va cuando falta
  caudal, y **no sube la H máxima**. Si la configuración no levanta, el script
  lo dice y sugiere la otra.
- **NPSH en serie:** la 2.ª bomba aspira con la H que le dio la 1.ª, así que su
  NPSHd es mucho mayor y la que cavita es la primera. En paralelo la succión es
  común.
- **Bombas distintas:** cargá `B{1}`, `B{2}`, …. Si cargás solo `B{1}`, se replica.
- **z1 mínima para no cavitar:** `margen_cavitacion` (CALCULOS SUELTOS), o
  `Q_OBJETIVO` con `INCOGNITA = 'z1'`.
- **Cambio de velocidad (semejanza):** está en CALCULOS SUELTOS. En paralelo hay
  que escalar **todas** las `B{k}`.
- **No cubre:** bifurcaciones, como una bomba que alimenta dos depósitos (2023
  jul), ni el paralelo con succión e impulsión propias antes de unirse.

---

## 5. Contra qué se verificó cada cosa

Los scripts se corrieron en Octave 5.2. La planilla se recalculó con Excel (por
COM) y reproduce los 4 exámenes resueltos que se usaron de referencia; abajo
figuran dos de ellos.

| Archivo | Caso de referencia | Resultado del script / planilla | Resuelto | Estado |
|---|---|---|---|---|
| Planilla, hojas 1-4 | 2025 feb 1, Ej. 2 | tc 49,07 min · Qrac 32,99 · Tp 0,549 / Tb 1,465 h · qp 20,83 m³/s/cm · QNRCS 43,63 m³/s a 1,37 h | 49,1 · 32,99 · 0,5491 / 1,4645 · 20,83 · 43,60 (manuscrito 43,4) | ✓ |
| Planilla, hoja 7 | 2025 feb 2, Ej. 3 | encharcamiento 10 min · Vinf 18,25 mm · Vesc 10,75 mm | 10 · 18,248 · 10,752 | ✓ |
| `FGV_trapezoidal.m` | 2020 dic, Ej. 1 | yc e y1 exactos con g = 9,8 · resalto 30,37 m · F 113,4 | resalto 30,14 · F 113,6 | ✓ (la diferencia viene de la g, ver §2) |
| `FGV_rectangular.m` | 2024 mar, a = 0,35 y a = 0,6 | corre los dos casos | — | ✓ |
| `FGV_dos_lagos.m` | 2019 dic a/b/c + 2022 dic partes 1-3 | los 5 casos iguales al resuelto | — | ✓ |
| `FGV_circular.m` | 6 casos propios | yc / yn iguales a Python independiente | sin resuelto oficial | ✓ parcial |
| `Alcantarilla.m` | 2019 feb | valores oficiales | — | ✓ |
| `Bombas.m` serie | 2019 feb | Q 9,18 L/s · H 55,5 · 7,30 kW · NPSHd 9,00 | 9,13 · 55,5 · 7,3 kW · NPSHd ≈ 8,5 | **VERIFICAR NPSHd** |
| `Bombas.m` paralelo + kv | 2019 jul | Q 193,9 · 70,6 kW · kv 14,57 · z1 mín −2,34 | 70,1 kW · z1 mín −2,3 | ✓ |
| `Bombas.m` manómetros | 2018 jul | Q1 140,3 · Q2 60,1 L/s · 81,3 kW | — | ✓ |
| `Bombas.m` chorro + manómetro | 2022 dic | Q 6,06 L/s · 3,13 kW · z2 máx 34,30 | — | ✓ |
| `Bombas.m` sola + kv | 2020 dic | Q 182,5 · 212,9 kW · kv 66,60 | 183,6 · 213,5 · kv ≈ 67,6 (script viejo) | ✓ (diferencia = vs²/2g, ver §4) |

### VERIFICAR antes de confiar a ciegas

1. **NPSHd en 2019 feb serie:** el script da 9,00 m y el oficial ≈ 8,5 m. No
   cambia la conclusión (no cavita, NPSHr 7,46), pero no está explicado.
2. **Rh de sección rectangular llena (alcantarilla):**
   - Con el perímetro cerrado, h1 = 2,412.
   - Con P = 2H + B, h1 = 2,370.
   - El manuscrito da 2,40.

   El script usa el perímetro cerrado, que es lo físicamente correcto para un
   tubo lleno. Mirá qué usa la cátedra.
3. **2020 feb 2, inverso:** el script da Q 10,616 contra 10,6 del resuelto. Es
   redondeo, pero en ese resuelto la cota z es inconsistente entre partes.
4. **2018 jul, fuerza:** 20,79 contra 20,83, una diferencia del 0,2 %.
5. **NC(III) y umbrales AMC** de la planilla (ver §3).

Nada de esto reemplaza mirar el resultado con criterio: si un número no tiene
sentido físico (Q negativo, resalto fuera del canal, NPSHd absurda), revisá los
datos del bloque EDITAR ACA antes de copiarlo.

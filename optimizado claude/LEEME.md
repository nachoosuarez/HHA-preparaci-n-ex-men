---
title: HHA — planilla de eventos extremos y scripts Octave (versión ordenada)
tags: [HHA, FING, examen, octave, excel]
source: armado a partir de 24 exámenes resueltos (2018 jul – 2026 feb, rama claude/resueltos-hha) + planillas y scripts originales
---

# HHA — qué usar en el examen

Esta carpeta tiene **una planilla** (eventos extremos) y **tres supercódigos de
Octave**, uno por tema: FGV, alcantarilla y bombas. No hay interruptores que
elegir: en el bloque `EDITAR ACA` cargás los datos que da la letra, lo que no te
dan va en `[]`, y el script **detecta solo qué caso es**. Antes de los resultados
imprime `CASO DETECTADO: ...` con el porqué; mirá esa línea primero, si dice
otra cosa que la letra es que cargaste mal un dato.

```
optimizado claude/
├─ LEEME.md                  este archivo
├─ EventosExtremos_HHA.xlsx  hidrología: tc, Racional, NRCS, Tr, hietograma observado, Horton
└─ octave/
   ├─ FGV.m                  canales: compuerta, sin compuerta, dos lagos, circular
   ├─ Alcantarilla.m         alcantarilla llena, tipo 1 / tipo 2, circular o rectangular
   ├─ Bombas.m               punto de funcionamiento, potencia, NPSH; sola / serie / paralelo
   └─ motores/               lo que llama FGV.m por dentro: NO se abre ni se edita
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

### FGV → `FGV.m`

| La letra te da | Qué cargás (el resto en `[]`) | Caso que detecta | Frecuencia |
|---|---|---|---|
| Canal con **compuerta**, Q dato | `Q`, `b`, `m`, `A_COMPUERTA` | compuerta (trapezoidal o rectangular según m) | trap. 16 · rect. 9 |
| Abertura **mínima** por erosión | `A_COMPUERTA = 'min'`, `TAU_MAX` | compuerta con a_min | — |
| Canal **sin compuerta**, Q dato | `Q`, `b`, `m` | curva de remanso desde el control | — |
| Canal **entre dos lagos**, piden Q | `Q = []`, `H_LAGO_A`, `H_LAGO_B`, `L` | dos lagos | 11 |
| **Colector circular** a superficie libre | `D` | circular | pocos |
| Resalto / conjugados | — | sale solo en compuerta, canal S y circular | **20** |
| Escalón / relleno / estrechamiento | — | a mano con `Esp`, `alterno`, `Mom`, `conjugado` (CALCULOS SUELTOS) | 7 |

**El control de aguas abajo sale de `L` y `H_LAGO_B`:**

| `L` | `H_LAGO_B` | Control |
|---|---|---|
| `[]` | `[]` | canal **muy largo**: aguas abajo se recupera yn |
| cargado | `[]` | **caída libre** a L metros |
| cargado | cargado | **lago** de tirante H_LAGO_B a L metros |

`m = 0` (o `[]`) es rectangular y además imprime las fórmulas cerradas
(q = Q/b, Bélanger).

### Alcantarilla → `Alcantarilla.m` (8 ejercicios)

| Cargás | Detecta |
|---|---|
| `Q`, con `Y1 = []` | te dan el caudal → calcula el tirante aguas arriba y1 |
| `Y1`, con `Q = []` | te dan el nivel (evento extremo) → calcula qué Q pasa |
| `D` | tubo circular |
| `D = []`, `B_alc`, `H_alc` | celda rectangular |
| `H4` | h4 dato (lago, o tirante que te dio antes un FGV) |
| `H4 = []` | h4 = yn del canal aguas abajo |

### Bombas → `Bombas.m` (un ejercicio por examen)

| Te piden | Qué cargás en EDITAR ACA | Frecuencia |
|---|---|---|
| **NPSH disponible vs requerido** / ¿cavita? | nada extra: sale siempre | **23** |
| **Potencia consumida** | nada extra | **23** |
| **Punto de funcionamiento** | nada extra | 16 |
| Dos bombas, **serie o paralelo** | `NB = 2`, `CONFIG = []`: lo decide solo (ver abajo) | 9 + 3 |
| Lecturas de **manómetro** → Q de cada bomba | `MANOMETROS = [pA pB]`, `D_MAN` | 7 |
| Qué **kv** de válvula da un Q dado | `Q_OBJETIVO`, `INCOGNITA = 'kv'` | 5 |
| Cota máxima de descarga / mínima de succión | `INCOGNITA = 'z2'` / `'z1'`, o `margen_cavitacion` | — |
| Succión con **manómetro** en la cañería | `p1` = lectura (con `p1 = []` es tanque abierto) | — |
| Descarga en **chorro** por tobera | `D_TOBERA` (con `[]` llega a tanque) | — |

**Serie o paralelo, cómo decide:** compara la H a caudal cero de la bomba con
el desnivel estático Hest. Si **ninguna llega** (H0 ≤ Hest) es **serie**; si
alguna ya levanta, lo que falta es caudal y es **paralelo**. Igual imprime el
punto de funcionamiento de las dos configuraciones para que compares. Si la
letra impone una, poné `CONFIG = 'serie'` o `'paralelo'` y se respeta.

---

## 2. Cómo correr los scripts

1. Abrí el `.m` en Octave (o en VS Code con la extensión de Octave).
2. Editá **solo** el bloque `%% ===== EDITAR ACA =====`. Cada variable trae su
   comentario con unidades. Lo que la letra no da va en `[]`.
3. Corré con **F5**, o escribí el nombre del script en la consola, parado en la
   carpeta `octave/`. `FGV.m` necesita la carpeta `motores/` al lado.
4. En la consola sale primero `CASO DETECTADO` (chequealo contra la letra) y
   después **RESULTADOS A ENTREGAR**: es lo que va a la hoja de examen. Después
   se abre el gráfico.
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

### `FGV.m` — compuerta

- Te dice si la descarga es libre o ahogada, dónde queda el resalto, la fuerza
  sobre la compuerta, la potencia disipada, la abertura máxima para descarga
  libre y la abertura mínima por `TAU_MAX`.
- El gráfico tiene dos paneles, el perfil completo y el detalle de la compuerta y
  el resalto, porque una M1 de varios km aplasta todo lo demás.

### `FGV.m` — canal sin compuerta

- Integra desde el control (caída o lago) hacia aguas arriba y te da la curva
  (M1, M2, S1…), dónde llega a yn y el tirante al inicio del canal (x = 0).
- Canal S con lago alto: ubica el resalto (donde la S1 baja hasta conj(yn)) y su
  potencia disipada. Si el lago queda por debajo de conj(yn), avisa que el
  resalto se va al lago.
- Verificado contra un paso directo independiente en Python, en 6 casos: yc, yn,
  distancia a yn, tirante al inicio y posición del resalto coinciden. **No tiene
  resuelto oficial con el que contrastarlo.**

### `FGV.m` — dos lagos

- Entrada: E(y0) = hLA, sin pérdidas. Salida: y(L) = hLB, o yc si hLB < yc.
- Da Q máximo, el rango de hLB en que Q no depende de hLB (canal M) y el rango
  de hLB con resalto dentro del canal (canal S).
- Si te dan **cotas absolutas**, convertilas a tirantes sobre el fondo. La
  fórmula está en el encabezado.
- No encadena dos tramos de distinta pendiente.

### `FGV.m` — circular

- Control: caída libre al final, o tirante conocido (`H_LAGO_B` al final, o
  `X_CTRL` / `Y_CTRL` en otro punto). Da yc, yn (y el segundo yn cuando Q está
  entre Q lleno y Q máximo) y si el colector **entra en carga**.
- **No hay resuelto oficial con el que contrastarlo.** Los yc y yn se
  verificaron contra un cálculo independiente en Python, en 6 casos.

### `Alcantarilla.m`

- Cubre solo **tipo 1** (salida ahogada) y **tipo 2** (salida libre, tubo lleno).
  Tipos 3 a 6 no: el script avisa si y1/D < 1,5, pero no los resuelve.
- El script **asume alcantarilla larga** (tipo 2). La decisión entre larga y
  corta va con el ábaco del teórico (Fig. 3.2.5 / 3.2.6).
- h4: con `H4 = []` toma el yn del canal de aguas abajo. Si lo cargás, es el
  nivel del lago o el tirante que te dio **antes** un FGV del cauce. Ese flujo es
  típico: primero corrés `FGV.m` para sacar h4, después la alcantarilla con `H4`
  cargado.
- Podés poner varios caudales (o varios y1) a la vez: `Q = [10 6]`. Si cargás H4,
  va uno por caudal.
- Las celdas rectangulares usan **perímetro cerrado** (tubo lleno). Ver
  VERIFICAR abajo.

### `Bombas.m`

- **Punto 1** (sale de `p1`):
  - `p1 = []`: superficie libre de un tanque o río (p1 = 0, v1 = 0).
  - `p1` cargado: lectura del manómetro en la cañería de succión; ahí sí se
    suma vs²/2g.
  - **Error viejo:** los scripts originales sumaban vs²/2g también con tanque.
    Por eso 2020 dic da kv 66,60 acá contra ≈ 67,6 en el script viejo: la
    diferencia es exactamente un vs²/2g.
- **Punto 2** (sale de `D_TOBERA`):
  - `D_TOBERA = []`: llega a un tanque y suma `K_SAL·vi²/2g`. Si la letra dice
    que "ki incluye todas las pérdidas", poné `K_SAL = 0`.
  - `D_TOBERA` cargado: sale a la atmósfera en chorro y suma vt²/2g. Sin tobera,
    poné `D_TOBERA = Di`.
- **Serie vs paralelo:** en serie se suman las H a igual Q; en paralelo se suman
  los Q a igual H y **no sube la H máxima**. El criterio automático (H0 contra
  Hest) está en §1. Si la configuración no levanta, el script lo dice.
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
| `FGV.m` compuerta trapezoidal | 2020 dic, Ej. 1 | yc e y1 exactos con g = 9,8 · resalto 30,37 m · F 113,4 | resalto 30,14 · F 113,6 | ✓ (la diferencia viene de la g, ver §2) |
| `FGV.m` compuerta rectangular | 2024 mar, a = 0,35 y a = 0,6 | corre los dos casos | — | ✓ |
| `FGV.m` dos lagos | 2019 dic a/b/c + 2022 dic partes 1-3 | los 5 casos iguales al resuelto | — | ✓ |
| `FGV.m` circular | 6 casos propios | yc / yn iguales a Python independiente | sin resuelto oficial | ✓ parcial |
| `FGV.m` sin compuerta | 6 casos propios | yc, yn, distancia a yn, y(0), resalto iguales a paso directo en Python | sin resuelto oficial | ✓ parcial |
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

---
title: HHA — casos de examen que los supercódigos no resolvían solos, y cómo los cubre octave_completo
tags: [hha, octave, fgv, bombas, alcantarilla, examen]
source: barrido de 24 exámenes (2018-2026) + bombas_datos; corridas con correr.py --completo
---

# Casos manuales de los exámenes HHA y cobertura de `octave_completo\`

Hay dos juegos de scripts:

- `octave\` → **los originales** (FGV.m, Alcantarilla.m, Bombas.m). No se tocaron.
  La regresión los vuelve a correr y los compara contra su propia salida anterior.
- `octave_completo\` → **la copia extendida**. Tiene el mismo bloque `EDITAR ACA` con
  variables nuevas y su propia carpeta `motores\`, que agrega `motor_tramos.m` y amplía
  `motor_compuerta.m` y `fun_trapecio.m`.

Se usa igual que los originales: abrís el `.m`, editás SOLO el bloque `EDITAR ACA` y
apretás F5. Lo que la letra no da va en `[]`.

Leyenda:
- **A** = automático.
- **B** = automático, pero hay que correr dos scripts o cargar un dato intermedio.
- **M** = sigue manual.
- **VERIFICAR** = el número no coincide del todo con el md o con la oficial, o no hay
  referencia contra la que compararlo.

---

## 1. Cómo se resolvían a mano las pasadas que no eran automáticas

En las resoluciones de los md, las pasadas manuales siempre usan una de cinco recetas,
y todas se apoyan en las funciones que ya estaban en `fun_trapecio.m`
(`Esp`, `Mom`, `alterno`, `conjugado`, `perfil`):

1. **Shooting en Q (fzero externo).** Se usa cuando el caudal es incógnita y el control
   está lejos del lago. Para cada Q de prueba: integrar el perfil desde el control
   (crítico, compuerta o lago B) hasta el lago A, y comparar `E(y(x_lago)) = H_LAGO_A`.
   El fzero sobre esa diferencia da Q.
   Casos: compuerta con lago a 1000 m (2018 dic); entrada steep (2019 jul, 2022 jul,
   2024 dic, 2025 F1); escalón con Q incógnita (2020 jul P3).
2. **Escalón como sección de control.** `E1 = E2 + Δz` y `Dmax = E1 − Ec`.
   - Si `Δz ≤ Dmax`, los tirantes antes y después del escalón son alternos de la
     misma E, y el flujo de aguas arriba no cambia.
   - Si `Δz > Dmax`, el escalón ahoga: va crítico en la cresta y la nueva energía
     aguas arriba es `E1 = Ec + Δz`. Desde ahí sale una M1 hacia atrás. Aguas abajo
     sale una M3 desde el alterno supercrítico, y el resalto queda donde
     `conjugado(M3) = curva subcrítica` de aguas abajo.
3. **Resalto por cruce de curvas.** Se integra la rama supercrítica (S2, M3, H3) hacia
   adelante y la subcrítica hacia atrás desde el control de aguas abajo. El resalto va
   en el x donde `conjugado(y_sup(x)) = y_sub(x)`.
   - Si hay tramos en serie, la curva subcrítica se sigue con la pendiente y el n del
     tramo donde se busca el resalto, no con los del tramo siguiente.
   - Trampa ya vista (2019 feb2): con la tolerancia por defecto del ODE, y(40 m) sale
     0.69 en vez de 0.724 y cambia la conclusión. Por eso el motor integra con
     RelTol 1e-8 y lo hace en dos pasadas.
4. **Umbral de H_LAGO_B (fzero externo sobre hLB).** Responde "¿qué nivel del lago
   mete el resalto en x*?". Es una función `x_resalto(hLB)` que se anula con fzero.
   El umbral de entrada al canal es `conj(y_sup en x=L)`, y el de "el lago no
   controla" es `yc`.
5. **Bombas con un parámetro libre (fzero anidado en el punto de funcionamiento).**
   Para cada valor del parámetro (z1, zB, z2, p, Ls, kv) se recalcula Q con
   `Hm(Q) = H_bomba(Q)`, y se busca el valor que cumple `NPSHd(Q) = NPSHr(Q)` o
   `Q = Q_objetivo`.
   - Error típico de las resoluciones a mano: dejar el Q fijo cuando en realidad
     cambia con el parámetro. Pasa en 2018 dic y en 2019 dic.
   - Hay casos donde la letra sí lo fija ("con el caudal de funcionamiento"). Para
     eso está `LIM_Q_FIJO`.

Ecuaciones sueltas que aparecían en los md:
- Fuerza sobre la compuerta o el escalón: `F = γ (M1 − M2)`.
- Potencia disipada: `Pdis = γ Q (E1 − E2)`, entre los **conjugados** del resalto y no
  entre yA y a.
- Pérdida en el resalto: `(y2 − y1)³/(4 y1 y2)` (rectangular).
- k de succión equivalente: `ks = ΔH_succ/(v²/2g) − f L/D`.
- Presión límite: `p_min = γ [NPSHr − z1 + Δh_succ + zB − (patm−pv)/γ]`.

---

## 2. Catálogo: qué no salía automático y dónde quedó

### 2.1 FGV (Ej. 1 de casi todos los exámenes)

| # | Caso | Exámenes | Antes | Ahora en `octave_completo` |
|---|---|---|---|---|
| F1 | Escalón / relleno de fondo: Dmax, ahogamiento, alternos, M3 + resalto, fuerza | 2019 feb2, 2020 jul, 2023 feb, 2024 feb, 2024 jul, 2025 F2 | M | **A**: `ESCALONES=[x altura]` |
| F2 | Tramos en serie (cambian S0, n, b o m), con resalto móvil | 2019 jul, 2020 feb, 2022 jul, 2023 jul, 2023 dic, 2024 dic | M | **A**: `TRAMOS=[L S0 n b m dz]`, una fila por tramo |
| F3 | Entrada steep: control crítico en x=0, `E(yc)=hLA` | 2019 jul, 2022 jul, 2024 dic, 2025 F1 | M | **A**: lo detecta solo dentro de TRAMOS (Q=[] + H_LAGO_A) |
| F4 | Nivel del lago B que pone el resalto en x* | 2019 jul P2, 2022 jul P3, 2025 F1 | M | **A**: `X_RESALTO=x*` → H_LAGO_B (ver 3.1, recién acelerado) |
| F5 | Rangos de hLB (umbral "no controla" / "resalto entra") | 2019 dic, 2022 dic | M | **A**: se imprimen los dos umbrales en el modo TRAMOS |
| F6 | Compuerta + lago aguas arriba con Q incógnita | 2018 dic | M | **A**: `Q=[]` + `A_COMPUERTA` + `H_LAGO_A` + `L_ARRIBA` |
| F7 | Abertura de compuerta para un tirante pedido aguas arriba | 2026 feb P3 | M | **A**: `A_COMPUERTA='y'`, `Y_ARRIBA=[d y]` |
| F8 | a_min por tensión rasante | 2025 F1 P2 y otros | ya estaba | A: `A_COMPUERTA='min'` + `TAU_MAX` |
| F9 | Tirante en un x pedido | varios | M (leer del gráfico) | **A**: `X_PEDIDO=[x1 x2 ...]` |
| F10 | Escalón permanente (el fondo sube y no vuelve a bajar) | 2024 jul (así lo resuelve el examen) | M | **A**: TRAMOS con `dz_inicio` en el 2.º tramo |
| — | Compuerta **combinada** con tramos | — | M | **sigue M**: está en "NO CUBRE" del encabezado |
| — | Circular con compuerta o con Q incógnita | no apareció en examen | M | sigue M |
| — | Estrechamiento local (cambio de b sin largo) | — | M | sigue M: a mano con `Esp`/`alterno`/`conjugado` |
| — | Lugar del resalto con tensión rasante máxima en el perfil | 2025 F1 P2 | M | **sigue M**: `tau(y,...)` queda cargada, pero no se barre x(τ_max) |

### 2.2 Alcantarilla

| Caso | Exámenes | Antes | Ahora |
|---|---|---|---|
| Tipo 1 / 2 llena, Q dato → y1 | 2019 feb, 2020 feb2 P2 | A | A (además acepta varios Q en un vector) |
| y1 dato → Q (evento extremo) | 2020 feb2 P3 | M (iterar) | **A**: `Q=[]`, `Y1=...` |
| Celda rectangular | 2020 feb2 | parcial | **A**: `D=[]` + `B_alc`, `H_alc`, con perímetro cerrado 2(B+H) |
| h4 sacado del perfil FGV del cauce | 2020 feb2 | M | **B**: primero FGV.m con el lago, después ese tirante va en `H4`. Si h4 < H (Tipo 2), h4 no entra en la cuenta y no hay que iterar. Así salió en 2020 feb2 P3 |
| Tipos 3 a 6 (entrada no ahogada o alcantarilla corta) | no apareció resuelto | M | sigue M: el script avisa si y1/D < 1.5 |

### 2.3 Bombas (Ej. 3/4)

| # | Caso | Exámenes | Antes | Ahora (`Bombas.m` completo) |
|---|---|---|---|---|
| B1 | Dos bombas DISTINTAS en paralelo | 2018 jul, 2025 F2 | M | **A**: `B{2}` cargada aparte |
| B2 | Manómetros [pA pB] en las bridas → H, ks equivalente | 2018 jul, 2024 feb | M | **A**: `MANOMETROS`, `D_MAN` |
| B3 | Un manómetro en la impulsión → z2 o z1 incógnita | 2020 feb2, 2022 jul | M | **A**: `MAN_IMP=[p z]` + `INCOGNITA='z2'`/`'z1'` |
| B4 | Cota / presión / largo límite de cavitación, con Q recalculado o fijo | 2018 dic, 2019 dic, 2020 jul, 2020 feb, 2024 jul, 2024 mar, 2026 | M | **A**: `LIMITE_CAV` + `LIM_Q_FIJO` (+ `L_TOTAL` para Ls) |
| B5 | Presión o cota para lograr un Q | 2026 P2, 2025 F1 | M | **A**: `Q_OBJETIVO` + `INCOGNITA='p2'`/`'p1'`/`'z2'`/`'z1'`/`'kv'` |
| B6 | Elegir la válvula por V < V_max, con tabla de kv | 2024 dic | M | **A**: `V_MAX` + `KV_TABLA` |
| B7 | Descarga en chorro por tobera; presión antes de la tobera | 2018 dic, 2023 jul, 2024 dic, 2024 feb | parcial | **A**: `D_TOBERA` |
| B8 | Bifurcación en N ramas iguales con toberas | 2023 jul | M | **A**: `N_RAMAS`, `Lr/Dr/kr/eps_r` |
| B9 | Succión desde tanque presurizado, o desde un manómetro | 2020 feb, 2019 feb2, 2024 mar | parcial | **A**: `p1_tanque` / `p1` |
| B10 | Paralelo con succiones independientes | 2023 dic P4 (solo planteo, sin números) | M | **A**: `SUCC_INDIV=true`, con 4 incógnitas Q1, Q2, HN, Qt |
| B11 | NPSHd según la temperatura del agua | 2025 F2 P4 | M | **A**: `T_AGUA=[10 20 30]` |
| B12 | Evaluar con un Q que no es el de funcionamiento | 2023 jul P1 | M | **A**: `Q_EVAL` |
| B13 | Serie vs paralelo, cuántas bombas | 2019 feb, 2024 mar | parcial | **A**: `CONFIG=[]` lo decide y lo justifica |
| B14 | `K_SAL`: "ks, ki incluyen todas las pérdidas" | 2019 jul y otros | trampa | `K_SAL=0` / `1`, documentado |

### 2.4 Lo que sigue manual

- **Hidrología (Ej. 2/3), sigue en Excel o a mano.** No es parte de estos tres scripts:
  - inversión de Tr (tanteo, con o sin CA);
  - corrección AMC: `NC(I)=4.2·NC/(10−0.058·NC)`, `NC(III)=23·NC/(10+0.13·NC)`;
  - NC desde una Pef observada (`S=25400/NC−254`) y NC ponderado por grupo hidrológico;
  - Horton y encharcamiento;
  - tc de un cauce por tramos;
  - área urbanizable por C ponderado;
  - duración del hidrograma sobre un umbral;
  - balance de agua disponible y riego (`AD=CC−PMP`, `R=ETc−ETR`);
  - cuentas de una línea (`C=Esc/Prec`).
- **Teóricos** y preguntas conceptuales.
- **FGV**: compuerta + tramos en el mismo canal, estrechamiento local, x(τ_max) sobre el
  perfil, alcantarilla Tipos 3 a 6.

---

## 3. Prueba contra los exámenes (`correr.py --completo <caso>`)

Valores leídos de las salidas en `CLAUDE TOOLS\temp\prueba_examen_2026feb\<caso>.txt`.

### 3.1 FGV

| Caso (examen) | Variables cargadas | Resultado script | Referencia (md / oficial) |
|---|---|---|---|
| 2026 feb P1 | `Q=[]`, `H_LAGO_A=1.5`, `L=4000` | Q = 19.6010 | coincide (original) |
| 2026 feb P3 | `A_COMPUERTA='y'`, `Y_ARRIBA=[500 1.8]` | a = 0.5477, y_comp = 2.2693 | oficial 0.5478 / 2.2694 ✔ |
| 2018 dic Ej1.2 | `Q=[]`, `A_COMPUERTA=0.35`, `H_LAGO_A=1.6`, `L_ARRIBA=1000`, `L=500` | Q = 4.1532 | dado como OK en la ronda anterior; no lo recontrasté en esta pasada, **VERIFICAR** |
| 2024 feb Ej1 | `ESCALONES=[700 0.5]`, Q=[] | Q = 11.973 (con escalón) / 11.975 (sin); Dmax = 0.0422 | md ✔ |
| 2025 F2 P2 | `ESCALONES=[2700 0.10]` | Dmax = 0.1222 | md 0.1223 ✔ |
| 2025 F2 P3 | `ESCALONES=[2700 0.35]` | resalto a 10.87 m del escalón | md 10.73 — **VERIFICAR** (1.3 %) |
| 2024 jul | compuerta a=0.8 + `ESCALONES=[200 0.5]` | Dmax = 0.272; y1 = 4.583 | md ✔ |
| 2019 jul P1 | 2 TRAMOS, `H_LAGO_A=2`, `H_LAGO_B=2.6` | Q = 24.999 (entrada crítica) | md ✔ |
| 2019 jul P2 | idem + `X_RESALTO=35` | H_LAGO_B = 2.3568 (control fino: resalto en x = 35.03) — 222 s | md hLB = 2.354 ✔ (0.1 %) |
| 2022 jul P2 | 3 TRAMOS (steep / horizontal / M) | Q = 9.7924 | md ✔ |
| 2022 jul P3 | idem + `X_RESALTO=500` | H_LAGO_B = 1.6524 (control fino: resalto en x = 500.00) — 333 s | md hLB ≈ 1.65 ✔ |
| 2023 dic P1/P2 | 2 TRAMOS rectangulares | Q = 5.7042 / 4.9992 | md ✔ |
| 2024 dic P1/P2 | 2 TRAMOS (m 1 → 0.5) | Q = 10.2244; umbrales yc = 1.5596 y conj(yn) = 2.1337 | md ✔ |

### 3.2 Alcantarilla (2020 feb2)

| Caso | Resultado | Referencia |
|---|---|---|
| P2: Q = 10, h4 del cauce con lago 1.55 | y1 = 2.352 m, Tipo 1/2 según h4 | md ✔ |
| P3: y1 = 2.45 → Q | Q = 10.91 m³/s (Tipo 2, h4 < H: no hace falta iterar) | md 10.6–10.9; **VERIFICAR** contra la oficial |

### 3.3 Bombas

| Caso | Variables clave | Resultado script | Referencia |
|---|---|---|---|
| 2018 jul (2 distintas en paralelo, manómetros) | `NB=2`, `B{2}`, `MANOMETROS=[-44.1 240.1]` | Q = 200.4 L/s, H = 28.97 m | sin oficial legible — **VERIFICAR** |
| 2018 dic (z del aspersor mínima) | `LIMITE_CAV='z2'` | z2_min = 1.568 m | md 1.57; oficial 1.66 (la oficial deja Q fijo) |
| 2020 feb (p mínima en el tanque) | `p1_tanque=-10`, `LIMITE_CAV='p_tanque'` | p_min = −70.93 kPa | md −70.9; oficial −70.5 ✔ |
| 2022 jul (manómetro en la impulsión) | `MAN_IMP=[196.2 0.5]`, `INCOGNITA='z2'` | Q = 12.12 L/s, z_max = 13.84 m | md 13.84 ✔ |
| 2023 jul P1 (ramas + toberas) | `N_RAMAS=2`, `D_TOBERA=0.025`, `Q_EVAL` | Q = 1.89 L/s, H = 20.65 m | md 20.47, oficial 21.1 (la oficial usa Q total en las ramas) — **VERIFICAR** |
| 2024 dic (válvula por V<1.4) | `V_MAX=1.4`, `KV_TABLA` | kv = 27, Q = 3.63 L/s | md ✔ |
| 2024 mar (Ls máximo, serie) | `LIMITE_CAV='Ls'`, `L_TOTAL=870` | Ls_max = 62.34 m | md 61.7 — **VERIFICAR** (1 %) |
| 2024 jul (zB máxima) | `LIMITE_CAV='zB'`, `LIM_Q_FIJO` | zB_max = 16.974 m | md 16.97 ✔ |
| 2024 feb (ks desconocido) | `MANOMETROS=[-58.6 13.8]` | ks_eq = 4.454 | md 4.483, oficial 4.5 — **VERIFICAR** |
| 2026 P2 (p para Q = 110 L/s) | `Q_OBJETIVO=0.11`, `INCOGNITA='p2'` | p2 = 284.9 kPa | oficial 2.85e5 Pa ✔ |
| 2026 P3 (p límite de cavitación) | `LIMITE_CAV='p2'` | p2_min = 256.4 kPa | oficial 2.56e5 Pa ✔ |
| 2025 F2 (pv según T) | `T_AGUA=[10 20 30]` | NPSHd = 6.46 / 6.35 / 6.16 m; no cavita | md ✔ |
| 2023 dic (succión común / independiente) | `SUCC_INDIV=false/true` | Q = 213.7 L/s (indep.) | sin números en el examen — **VERIFICAR** |

Casos del catálogo que el script cubre por variables, **sin caso de prueba corrido**:
- 2019 feb2: tanque presurizado con descarga libre.
- 2025 F1: pm/γ ≥ 20 m como límite de presión.
- 2020 jul: z1 mínima con 3 bombas.

---

## 4. Guía rápida de las variables nuevas

**FGV.m**

- `TRAMOS=[L S0 n b m dz_inicio]`: una fila por tramo, el de aguas arriba primero.
  `dz_inicio` es el salto de fondo al arrancar el tramo (+ sube).
- `ESCALONES=[x altura]`: escalón o relleno local.
- `X_PEDIDO=[x...]`: tirante en esos x. En compuerta, x < 0 es aguas arriba.
- `X_RESALTO=x*`: busca el H_LAGO_B que deja el resalto en x*.
  - Primero hace un barrido rápido (16 valores de hLB con el perfil de una pasada) y
    un fzero.
  - Después controla el resultado con el perfil fino (imprime "control con perfil
    fino").
- `Q=[]` + `A_COMPUERTA` + `H_LAGO_A` + `L_ARRIBA`: compuerta con Q incógnita.
- `A_COMPUERTA='y'` + `Y_ARRIBA=[d y]`: abertura para un tirante pedido.
- `A_COMPUERTA='min'` + `TAU_MAX`: abertura mínima.
- `H_LAGO_B='yn'` con `L=[]`: canal muy largo al final del último tramo.

**Alcantarilla.m**

- `Q=[q1 q2]` → y1 de cada caudal; `Q=[]`, `Y1=...` → Q.
- `D=[]` + `B_alc`/`H_alc`: celda rectangular.
- `H4=[]` → h4 = yn del canal (`b_can`, `m_can`, `n_can`, `S0_can`).

**Bombas.m**

- `CONFIG` (`[]`, `'serie'`, `'paralelo'`) · `B{2}` (bomba distinta) · `SUCC_INDIV`.
- `p1` (manómetro de succión) / `p1_tanque` (tanque presurizado).
- `D_TOBERA` · `N_RAMAS` + `Lr`, `Dr`, `kr`, `eps_r` · `K_SAL`.
- `Q_OBJETIVO` + `INCOGNITA` · `V_MAX` + `KV_TABLA`.
- `MANOMETROS` + `D_MAN` · `MAN_IMP`.
- `LIMITE_CAV` + `LIM_Q_FIJO` (+ `L_TOTAL`) · `Q_EVAL` · `T_AGUA` · `HATM_PV`.

---

## 5. Regresión de los originales

`CLAUDE TOOLS\scripts-python\hha_octave_regresion.py` corre los casos de `octave\` y
los compara contra la línea base:

```powershell
python hha_octave_regresion.py nuevo; python hha_octave_regresion.py diff
```

Los logs quedan en `CLAUDE TOOLS\temp\hha_regresion\`.

Resultado de esta pasada: los 22 casos de los originales dan **IGUAL** a la línea base
(trapecio, compuerta rectangular, lagos, circular, alcantarilla y 5 de bombas).
`octave\` no cambió de comportamiento.

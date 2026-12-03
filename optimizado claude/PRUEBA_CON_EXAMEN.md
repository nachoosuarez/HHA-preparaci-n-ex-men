# Prueba de los 3 supercódigos y de la planilla con un examen real

Examen usado: **3 de febrero de 2026** (`EXAMENES/2026 Febrero/LetraExamenFebrero2026.pdf`).
Tiene canal con compuerta (Ej. 1), cuenca y evento observado (Ej. 2) y bombeo (Ej. 4).
No trae alcantarilla, así que `Alcantarilla.m` lo probé con el **Ej. 1 del 13/feb/2020**
(`EXAMENES/2020 feb 2.pdf`).

Todo lo que se corrió queda en [`prueba_2026feb/`](prueba_2026feb/):

| Archivo | Qué es |
|---|---|
| `correr.py` | Corre los `.m` sin abrir Octave. Mete el bloque de datos de cada caso al final de "EDITAR ACA" y guarda `<caso>.txt` + `<caso>.png` |
| `<caso>.txt` | Arriba, **el bloque de datos que se cargó**; abajo, la salida completa de Octave |
| `<caso>.png` | La figura que dibuja el código |
| `prueba_excel.py` | Copia la planilla, escribe **solo las celdas azules** por COM de Excel, recalcula y lee resultados |
| `EventosExtremos_HHA_2026feb_ej2.xlsx` | La planilla ya cargada con el Ej. 2: abrila y mirá cada hoja |
| `excel_ej2.txt` | Lo que leyó `prueba_excel.py` de cada hoja |

**Para hacerlo vos a mano:** abrís el `.m` en Octave, pegás en "EDITAR ACA" las líneas que figuran
como "BLOQUE CARGADO" en el `.txt` del caso y le das F5. Es exactamente lo mismo que hizo `correr.py`.

**De dónde salen las respuestas "oficiales":**

- Ej. 1 y Ej. 4 de 2026: `SolEjercicios1y4.pdf`, manuscrito de la cátedra.
- Ej. 2 de 2026: `ExamenHHA202602 - Ej2 - solucion.pdf`, de una página.
- 2020: el manuscrito de las páginas 3, 5 y 7 de `2020 feb 2.pdf`, más `resueltos/2020 feb 2/RESOLUCION.md`.

---

## 1. `FGV.m` — Ej. 1 de feb 2026 (canal trapezoidal, compuerta)

### Letra

> Un lago A descarga a un canal de L = 4000 m que termina en una **caída libre**. Sección
> trapezoidal b = 5,5 m, talud m = 1, n = 0,012, S₀ = 0,001. Nivel del lago A: h_LA = 1,5 m
> sobre el fondo del canal.
> 1) Caudal, tipo M o S y superficie libre.
> 2) A **800 m antes de la caída libre** hay una compuerta de fondo con a = 0,8 m. ¿Libre o
>    ahogada? Caudal, tipo y superficie libre.
> 3) 500 m aguas arriba de la compuerta el tirante no puede superar 1,8 m. ¿Cuál es la
>    **mínima abertura**?

### P1: caudal entre lago y caída libre

**Datos cargados** (`fgv_p1.txt`):
```
Q=[]; b=5.5; m=1; D=[]; S0=0.001; n=0.012; g=9.81;
A_COMPUERTA=[]; L=4000; H_LAGO_A=1.5; H_LAGO_B=[];
```
`Q = []` porque Q es la incógnita. `H_LAGO_B = []` porque al final no hay lago: hay caída libre.

**Qué hizo el código:**
1. DETECTOR: `CASO DETECTADO: CANAL TRAPEZOIDAL ENTRE DOS LAGOS, Q incognita, descarga LIBRE al final (porque Q = [] y H_LAGO_B = [])`.
2. Calcula el Q máximo posible, con entrada crítica y E(yc) = h_LA: 20,44 m³/s.
3. Shooting sobre Q. Para cada Q prueba arranca en yc al final (caída libre), integra la FGV
   hacia aguas arriba y busca que en la entrada E = h_LA = 1,5 m.
4. Converge en **Q = 19,601 m³/s**, con yc = 1,0213 m y yn = 1,1926 m. Como yn > yc, el canal es
   **tipo M**. Con 4000 m, el agua llega a yn enseguida y la **M2** baja a yc recién en los
   últimos ~234 m, desde x = 3766 m.

| | Código | Oficial (manuscrito) |
|---|---|---|
| Q | 19,601 m³/s | 19,59 |
| yn | 1,1926 m | 1,18 |
| yc | 1,0213 m | 1,02 |
| Tipo y curva | M, curva M2 al final | M, M2 |

### P2: compuerta a = 0,8 m

**Datos cargados** (`fgv_p2.txt`). Q ya no es incógnita: es el de P1, porque la compuerta no
llega a influir sobre el lago (lo comprueba el propio código, ver abajo).
```
Q=19.6010; b=5.5; m=1; S0=0.001; n=0.012; g=9.81;
A_COMPUERTA=0.8; L=800; L_ARRIBA=3200;
```
`L = 800` es el tramo entre la compuerta y la caída libre. `L_ARRIBA = 3200` es el tramo entre
el lago y la compuerta (4000 − 800).

**Qué hizo el código:**
1. DETECTOR: `CANAL TRAPEZOIDAL con COMPUERTA a = 0.800 m, CAIDA LIBRE a L = 800.0 m`.
2. a = 0,8 < yc, así que aguas arriba queda el **alterno subcrítico** de a, por energía específica
   constante: **y₁ = 1,3362 m**, sobre una curva M1.
3. Aguas abajo integra la M3 desde a. La compara con el conjugado de la M2 que viene desde la
   caída libre y encuentra el **resalto a 25,19 m** de la compuerta (0,866 → 1,192 m).
   **Descarga libre**, porque el conjugado de lo que hay aguas abajo es menor que el de a.
4. Aguas arriba integra la M1 y llega a yn (±1 %) a **451 m** de la compuerta. Como 451 m es
   menos que 3200 m, la entrada del lago sigue en yn y **Q no cambia**.
5. Con código extra (`[PRUEBA]` en el `.txt`) se pidió además y(−500 m) = **1,2011 m**.

| | Código | Oficial |
|---|---|---|
| y₁ (aguas arriba de la compuerta) | 1,3362 m | a' = 1,33 |
| Resalto | x = 25,19 m | 25,5 m |
| Descarga | libre | libre |
| y a 500 m aguas arriba | 1,2011 m | 1,2 |

### P3: mínima abertura para que y(−500) ≤ 1,8 m

**Esto no lo trae el supercódigo como caso propio.** Es un problema inverso, y lo resolví con
código extra al final del script (`EXTRA_P3` en `correr.py`):

- `fzero` busca el tirante y_g en la compuerta tal que la M1 integrada 500 m hacia aguas arriba
  dé exactamente 1,8 m. Resultado: **y_g = 2,2693 m**, con E = 2,3323 m.
- La abertura es el **alterno supercrítico** de esa E: **a_min = 0,5477 m**.
- Comprobación (`fgv_p3chk.txt`): se volvió a correr el `FGV.m` normal con `A_COMPUERTA = 0.5477`
  y dio y(−500) = **1,8002 m**. Cierra.

Ojo: con menos abertura el tirante sube, así que "no superar 1,8" da una abertura **mínima**,
no máxima.

| | Código | Oficial |
|---|---|---|
| Tirante en la compuerta | 2,2693 m | 2,27 |
| a mínima | 0,5477 m | 0,547 |

---

## 2. `Bombas.m` — Ej. 4 de feb 2026 (una bomba, tanque a presión)

### Letra

> Tanque de succión Ts a superficie libre (z = −1), bomba en z = 0, tanque de impulsión Ti a
> presión (z = 9) con Pi entre 1·10⁵ y 3·10⁵ Pa.
>
> Cañerías: D = 350 mm, ε = 0,05 mm. Succión Ls = 25 m con ks = 4; impulsión Li = 2500 m con ki = 8.
>
> Curva de la bomba:
>
> | Q (m³/s) | 0 | 0,05 | 0,1 | 0,15 | 0,2 | 0,25 |
> |---|---|---|---|---|---|---|
> | H (m) | 53 | 51 | 48 | 43 | 37 | 30 |
> | η (%) | 50 | 63 | 70 | 73 | 71 | 67 |
> | NPSHr (m) | 5 | 6 | 7,8 | 10 | 13,7 | 20 |
>
> 1) Rango de Q y H para Pi entre 1·10⁵ y 3·10⁵ Pa.
> 2) Pi para que Q = 0,11 m³/s; con eso, H, f y verificación de cavitación.
> 3) Pi mínima para que no cavite.

**Datos comunes cargados** (los mismos en los cuatro `bomb_*.txt`):
```
NB=1; CONFIG=[]; B{1}.Q=[0 .05 .1 .15 .2 .25]; B{1}.H=[53 51 48 43 37 30];
B{1}.eta=[50 63 70 73 71 67]; B{1}.NPSHr=[5 6 7.8 10 13.7 20];
z1=-1; p1=[]; Ls=25; Ds=0.35; ks=4; eps_s=0.05e-3; zB=0;
z2=9; Li=2500; Di=0.35; ki=8; kv=0; eps_i=0.05e-3;
g=9.81; rho=1000; nu=1e-6; HATM_PV=10.09;
```
`p1 = []` le dice al detector que la succión es un tanque abierto (p1 = 0, v1 = 0). La presión
del tanque de impulsión entra en `p2`, en kPa manométricos, y el código la suma como p2/γ a la
cota z2.

`HATM_PV = 10,09 m` es (p_atm − p_v)/γ. **No lo da la letra: es el valor por defecto del
código.** Si en el examen te dan otro, cambialo.

DETECTOR, igual en todos: `CASO DETECTADO: 1 BOMBA, succion desde TANQUE abierto (v1 = 0), descarga a TANQUE`.

### P1: rango de Q y H

Dos corridas: `p2 = 100` (Pi = 1·10⁵ Pa) y `p2 = 300` (Pi = 3·10⁵ Pa). En cada una, el código:
1. Arma la curva de la instalación: H = Δz + p2/γ + (f·L/D + Σk)·v²/2g, con f de Colebrook en
   cada Q. Más la pérdida de salida.
2. Interpola la curva de la bomba y busca la intersección con `fzero`.
3. En ese punto calcula η, potencia, NPSHr (interpolado) y
   NPSHd = HATM_PV + z₁ − z_B − ΔH_succión.

| | Código | Oficial |
|---|---|---|
| Pi = 1·10⁵: Q, H | 0,1757 m³/s · 40,05 m | 0,174 · 40,10 |
| Pi = 3·10⁵: Q, H | 0,1030 m³/s · 47,76 m | 0,1023 · 47,77 |

**Lo que el código agrega y el oficial no dice:** con Pi = 1·10⁵ Pa da NPSHr = 11,66 m contra
NPSHd = 8,23 m, es decir que **cavita**. Es coherente con P3: la Pi mínima sin cavitación es
≈2,5·10⁵ Pa, mayor que 1·10⁵. El rango "posible" de P1 incluye entonces una zona donde la bomba
cavita.

### P2: Pi para Q = 0,11 m³/s

**Datos cargados:** `p2=0; Q_OBJETIVO=0.11; INCOGNITA='z2';`. El código no tiene una incógnita
"presión", pero una presión en el tanque es lo mismo que subir la cota: z2_eq = z2 + Pi/γ.
Le pedí que despeje z2 con p2 = 0.

**Qué hizo:**
1. H de la bomba en Q = 0,11 → **47,17 m**.
2. Despeja la z2 que hace que la instalación pase por ese punto: **z2 = 38,04 m**.
3. Pi = γ·(38,04 − 9) = 9810·29,04 ≈ **2,849·10⁵ Pa**.
4. En ese punto: v = 1,143 m/s, **f = 0,0153** (en succión e impulsión, porque el diámetro es el
   mismo), NPSHr = 8,19 m, NPSHd = 8,75 m. **No cavita**, con margen de 0,56 m.

| | Código | Oficial |
|---|---|---|
| H | 47,17 m | — |
| Pi | 2,849·10⁵ Pa | ≈2,82·10⁵ |
| NPSHr | 8,19 m | ≈8,24 |
| ¿Cavita? | no | no |

La diferencia en Pi y NPSHr viene de cómo se interpola la curva de la bomba entre puntos de la
tabla: el código usa pchip y el manuscrito parece interpolar lineal. Es mi lectura y no la
comprobé: **VERIFICAR**.

### P3: Pi mínima sin cavitar

**Tampoco es un caso propio del supercódigo.** Lo resolví con código extra (`EXTRA_BOMB_P3`):

1. `fzero` busca el Q tal que NPSHd(Q) = NPSHr(Q). La succión no depende de Pi, así que ese Q
   límite es único: **Q_lim = 0,1219 m³/s**.
2. H de la bomba en Q_lim = 46,03 m. Despejando la z2 equivalente → 35,14 m →
   **Pi_min = γ·(35,14 − 9) = 256 448 Pa ≈ 2,56·10⁵ Pa**.
3. Si Pi baja de eso, Q sube por encima de 0,1219 y la bomba cavita.

| | Código | Oficial |
|---|---|---|
| Q límite | 0,1219 m³/s | 0,1198 |
| Pi mínima | 2,56·10⁵ Pa | 2,54·10⁵ |

Misma causa de diferencia que en P2: la interpolación de NPSHr.

---

## 3. `Alcantarilla.m` (más `FGV.m` para el cauce) — Ej. 1 del 13/feb/2020

### Letra

> Alcantarilla rectangular de hormigón, H = 1,5 m, B = 2 m, embocadura r/H = 0,02, L = 20 m,
> n = 0,013, S₀ = 0,003. Descarga a un cauce rectangular b = 3,5 m, S₀ = 0,0003, n = 0,009, que
> llega a un lago **200 m** aguas abajo.
> 2) Con Q de diseño = 10 m³/s y lago en 1,55 m: tipo de flujo, perfil en el cauce y tirante
>    aguas arriba.
> 3) Evento con y₁ = 2,45 m y lago en 1,25 m: ¿se superó el caudal de diseño?

La parte 1 (Tr por Racional) es de la planilla, no de este código.

### P2: Q = 10 → y₁

**Paso 1, el cauce con `FGV.m`** (`cauce_p2.txt`):
```
Q=10; b=3.5; m=0; S0=0.0003; n=0.009; g=9.8; A_COMPUERTA=[]; L=200; H_LAGO_B=1.55;
```
- DETECTOR: `CANAL RECTANGULAR SIN COMPUERTA, LAGO de tirante 1.550 m a L = 200.0 m`.
- yc = 0,941 m, yn = 1,654 m. El lago está entre los dos, así que la curva es **M2**.
- Integrando desde el lago, a 200 m (en la alcantarilla) da **y = 1,5636 m**.

**Paso 2, la alcantarilla** (`alc_p2.txt`), con ese tirante como h₄:
```
Q=10; Y1=[]; H4=1.5636; B_alc=2; H_alc=1.5; Ntubos=1; n_alc=0.013; L_alc=20; S0_alc=0.003; rD=0.02;
```
- DETECTOR: `ALCANTARILLA llena, celda RECTANGULAR, te dan Q -> calcula y1, h4 DATO`.
- h₄/H = 1,042 ≥ 1, así que la salida está ahogada → **TIPO 1**.
- h₁ = h₄ + pérdidas (entrada con C_D(r/H = 0,02) = 0,88, más Manning en 20 m) = **2,4119 m**.
- Restando z = S₀·L = 0,06 queda **y₁ = 2,3519 m**.

| | Código | RESOLUCION.md | Manuscrito |
|---|---|---|---|
| y en el cauce junto a la alcantarilla | 1,5636 m | 1,56 | 1,56 |
| Tipo | 1 | 1 | 1 |
| h₁ / y₁ | 2,412 / 2,352 m | y₁ = 2,31 | h₁ ≈ 2,4 |

La diferencia con la RESOLUCION está en el radio hidráulico de la celda llena. El código usa
perímetro cerrado, Rh = A/(2B + 2H) = 0,4286 m; la RESOLUCION usó 0,60. El manuscrito (2,4)
cae más cerca del código. **VERIFICAR** qué Rh usa la cátedra.

### P3: y₁ = 2,45 → Q

Acá cauce y alcantarilla dependen uno del otro: h₄ depende de Q, y Q depende del tipo de flujo,
que a su vez depende de h₄. Lo itera uno a mano:

1. **Q de prueba = 12** en el cauce con el lago en 1,25 m → y(alcantarilla) = 1,4304 m.
2. **Alcantarilla** (`alc_p3.txt`) con `Q=[]; Y1=2.45; H4=1.4304;`
   - DETECTOR: `te dan y1 -> calcula Q, h4 DATO`.
   - h₄/H = 0,954 < 1, salida libre → **TIPO 2**. Sale a tubo lleno y h₃ = H.
   - Balance con y₁ = 2,45 → **Q = 10,9117 m³/s**.
   - y₁/H = 1,633 ≥ 1,5, así que la entrada está ahogada: el Tipo 2 vale.
3. **Comprobación**: el cauce con Q = 10,9117 (`cauce_p3.txt`) da y(alcantarilla) = 1,3785 m,
   todavía < 1,5. Sigue siendo Tipo 2. Como en Tipo 2 el Q **no depende de h₄** (mientras
   h₄ < H), la iteración cierra en una vuelta.

| | Código | RESOLUCION.md | Manuscrito |
|---|---|---|---|
| Tipo | 2 | 2 | 2 |
| Q del evento | 10,91 m³/s | 10,889 | 10,6 |
| ¿Supera Q = 10? | sí | sí | sí |
| y en el cauce junto a la alcantarilla | 1,3785 m | 1,37 | — |

---

## 4. `EventosExtremos_HHA.xlsx` — Ej. 2 de feb 2026 (cuenca + evento observado)

### Letra

> Alcantarilla en el punto de cierre X = 460 km, Y = 6620 km (Artigas). Tabla 1:
> A = 8,9 km², L = 3715 m, ΔH = 80 m (desnivel del cauce), S = 5,7 % (pendiente media de la
> **cuenca**). Pastizal en condición hidrológica buena, flujo concentrado.
> 1) Q de diseño, Tr = 10 años, justificando el método.
> 2) Evento registrado en un pluviómetro, en bloques de 7 min:
>
> | t (min) | 0-7 | 7-14 | 14-21 | 21-28 | 28-35 | 35-42 | 42-49 | 49-56 | 56-63 | 63-70 | 70-77 | 77-84 |
> |---|---|---|---|---|---|---|---|---|---|---|---|---|
> | P (mm) | 1 | 3 | 7 | 10 | 12 | 24 | 10 | 8 | 5 | 3 | 1 | 1 |
>
> 2.1) Tr de la intensidad máxima.
> 2.2) Qmax del evento (enero → estación de crecimiento; P de los 5 días previos = 38 mm).
> 2.3) ¿Se superó el diseño? ¿Durante cuánto tiempo?

### Lo que se lee a mano antes de tocar la planilla

La planilla no lee figuras. Estos tres datos salen de gráficos o tablas del curso:

| Dato | Valor | De dónde |
|---|---|---|
| P(3,10) | 98 mm | Mapa de isoyetas en X = 460, Y = 6620 |
| NC | 80 | Fig. 3.1.20: pastizal bueno, grupo **D** |
| C (Racional) | 0,38 | Tabla de Chow: pastizal bueno, Tr 10 |

**Aviso:** estos tres valores **los tomé de la solución oficial**, no los leí yo de los gráficos.
En el examen los leés vos.

El grupo D tampoco está en la letra que se extrae del PDF. Es el que usa la solución, y con NC =
80 para pastizal bueno es coherente con grupo D.

### Celdas azules cargadas

| Hoja | Celda | Valor | Qué es |
|---|---|---|---|
| 1 CUENCA | B5 | 8,9 | A (km²) |
| | B6 | 3,715 | L del cauce (**km**) |
| | B7 | 80 | ΔH del cauce (m) |
| | B8 | 5,7 | S de la cuenca (%): **no se usa para Kirpich** |
| | B9 | D | grupo hidrológico |
| | B10 | 98 | P(3,10) (mm) |
| | B11 | 10 | Tr de diseño |
| | B13 / B14 | 1 / II | — / AMC de diseño |
| | A18, B18, D18, E18 | Pastizal bueno, 100 %, NC 80, C 0,38 | tabla de usos (una sola fila) |
| | B30 | crecimiento | estación |
| 5 TR INVERSO | B16, B17, B18 | 24 mm, 7 min, SI | bloque máximo, su duración, ¿pluviómetro? |
| 6 OBSERVADO | B4 | 7 | Δt del hietograma (min) |
| | B6, B7 | 38, crecimiento | P de 5 días previos y estación |
| | B16:B27 | 1, 3, 7, 10, 12, 24, 10, 8, 5, 3, 1, 1 | hietograma |
| | S41 | SI | registro de pluviómetro (CA = 1) |

### Cómo trabajó cada hoja

**1 CUENCA**
- Pondera NC y C por área: 80 y 0,38.
- tc por Kirpich con la pendiente **del cauce**: S = ΔH/L = 80/3715 = 2,153 %, no el 5,7 % de la
  cuenca. Da tc = 0,8178 h = **49,07 min**.
- B38 decide el método: `20 min ≤ tc ≤ 1 h → AMBOS, se adopta el MAYOR`.
- CT(Tr = 10) = 1,000; S = 63,5 mm; Ia = 12,7 mm.

**2 RACIONAL**
- Con d = tc: CD = 0,5634 y CA(A = 890 ha) = 0,9806.
- P = 98·1·0,5634·0,9806 = 54,14 mm → i = 66,20 mm/h.
- Q = C·i·A/360 = **62,19 m³/s**.

**3 NRCS**
- Tormenta de diseño de duración tc en 7 bloques (Δt = tc/7), extendida a 12, con **bloque
  alterno**: el mayor (21,4 mm) va en la posición 7.
- Pe acumulada por NRCS con S = 63,5 → ΣPe = 26,48 mm de 69,03.
- Hidrograma unitario triangular: D = 0,1168 h, Tp = D/2 + 0,6·tc = 0,549 h, Tb = 2,667·Tp,
  qp = 0,208·A/Tp = 3,371 m³/s por mm.
- Suma un triángulo por bloque, desfasado Δt. Máximo **66,28 m³/s** a 1,367 h.

**4 ADOPTAR**
- Como 20 min ≤ tc ≤ 1 h, se queda con el mayor: **NRCS, 66,28 m³/s**.

**5 TR INVERSO (pregunta 2.1)**
- La intensidad máxima del evento es el bloque de 24 mm en 7 min.
- CD(7 min) = 0,2285; CA = 1, porque es un registro puntual de pluviómetro.
- CT = P/(P(3,10)·CD·CA) = 24/(98·0,2285·1) = 1,0718.
- Se despeja la IDF inversa, X = 10^((0,5786 − CT)/0,4312) y Tr = eˣ/(eˣ − 1), y da
  **Tr = 14,43 años**.

**6 OBSERVADO (preguntas 2.2 y 2.3)**
- B8 sugiere el AMC con P5d = 38 mm en estación de crecimiento. Cae entre los umbrales
  35,6 y 53,3, así que es **AMC II**: queda NC = 80, S = 63,5, Ia = 12,7.
- Pe de cada bloque del hietograma **observado**: ΣPe = 38,49 mm de 85.
- Mismo hidrograma unitario que en la hoja 3, con D = 7 min. Convoluciona los 12 bloques y da
  el hidrograma del evento (A67:C367, paso ≈ 1 min).
- **Qmax = 100,04 m³/s** a 1,249 h (B54).
- Compara con el diseño de la hoja 4 (66,28):
  - B60 = **SÍ** supera;
  - desde 0,981 h (B61) hasta 1,693 h (B62);
  - **43,3 min** (B63).
- La tabla M:S también da el Tr para cada duración (k bloques seguidos): k = 1 → 14,43 años,
  igual que la hoja 5. Sirve si te preguntan la lluvia de 14, 21, … min.

### Resultado contra el oficial

| Pregunta | Planilla | Oficial (`Ej2 - solucion.pdf`) |
|---|---|---|
| tc | 0,818 h = 49,1 min | 0,82 h = 49 min |
| Q Racional | 62,19 m³/s | 62,2 |
| Q NRCS | 66,28 m³/s | 66,3 |
| Q adoptado | 66,28 (NRCS) | NRCS |
| 2.1 Tr del bloque de 24 mm | 14,43 años | entre 14 (23,9 mm) y 15 (24,2 mm) |
| 2.2 Qmax del evento | 100,04 m³/s | 100 |
| 2.3 Superación | sí, de 0,981 a 1,693 h = 43,3 min | sí, de 0,98 a 1,70 h = 43 min |

---

## Resumen

| Herramienta | Examen | ¿Detectó bien el caso? | ¿Coincide con el oficial? |
|---|---|---|---|
| FGV.m | 2026 feb, Ej. 1 | sí (P1 dos lagos con caída libre; P2 compuerta) | sí, en las tres partes. P3 necesitó `fzero` extra |
| Bombas.m | 2026 feb, Ej. 4 | sí (tanque → tanque) | sí, a ±1 % en Pi. P3 necesitó `fzero` extra |
| Alcantarilla.m | 2020 feb-13, Ej. 1 | sí (Tipo 1 en diseño, Tipo 2 en el evento) | Q del evento sí; y₁ de diseño +0,04 m por el Rh |
| Planilla | 2026 feb, Ej. 2 | — | sí, en las 7 respuestas |

**VERIFICAR (abiertos):**
- Rh de la celda rectangular llena en `Alcantarilla.m`: perímetro cerrado o el criterio de la cátedra.
- Interpolación de la curva de la bomba: pchip o lineal. Es la causa de la diferencia de ~1 %
  en Pi de P2 y P3.
- Pi = 1·10⁵ Pa en P1 de Bombas cavita según el código. El oficial no lo comenta.
- Umbrales de AMC (35,6 / 53,3 en crecimiento) y NC(III): contrastar con la Fig. 3.1.21 del teórico.

**Qué no hacen solos los supercódigos:** los problemas **inversos con condición en otro punto**,
como "abertura mínima para que y(−500) ≤ 1,8" o "Pi mínima para no cavitar". Ahí se usa el
código del caso directo más un `fzero` de 5 líneas, que es el que figura en `correr.py`
(`EXTRA_P3`, `EXTRA_BOMB_P3`).

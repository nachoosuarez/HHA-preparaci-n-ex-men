# Preguntas teóricas de examen HHA (2008–2026)

Barrido de todas las letras de examen: texto directo de 2018–2026 y OCR de los
escaneados de 2008–2017, guardado en `CLAUDE TOOLS\temp\hha_letras_txt\`. Acá
solo entra lo que **no es cálculo**: definir, justificar, comparar, discutir.

Cada respuesta indica de dónde sale:

- **[Teórico p.N]**: texto leído del `Teórico HHA.pdf` del curso (IMFIA 2023).
- **[Resuelto]**: sale de la resolución del repo, ya contrastada contra la solución oficial.
- **VERIFICAR**: razonamiento propio que no leí en el material del curso. Contrastarlo antes de memorizarlo.

---

## 1. Lo que más se repite (estudiar sí o sí)

| # | Pregunta | Veces | Exámenes |
|---|---|---|---|
| 1 | Justificar Racional vs NRCS (qué método y por qué) | ~17 | 2012 dic, 2013 ago/dic, 2014 feb/jul, 2015 dic, 2016 jul, 2017 feb2/jul, 2018 jul/dic, 2019 jul, 2023 jul, 2024 feb/jul/mar, 2025 feb1/2, 2026 feb |
| 2 | Urbanización/canalización (baja tc): comparar y discutir el hidrograma | 6 | 2012 dic, 2020 dic, 2024 jul, 2024 mar, 2025 feb2, 2026 feb |
| 3 | Definir tiempo de encharcamiento | 3 | 2018 jul, 2019 jul, 2025 feb2 |
| 4 | Definir hidrograma unitario + hipótesis | 3 | 2018 feb, 2019 feb2, 2025 feb1 |
| 5 | Serie o paralelo / mínimo número de bombas, justificar | 3 | 2015 feb, 2024 mar, 2026 feb |
| 6 | Alternativa más conveniente en energía (bombeo) | 4 | 2010 dic, 2012 abr, 2014 feb, 2016 dic |
| 7 | Definir tiempo de concentración | 2 | 2017 jul, 2023 jul |
| 8 | Ecuación de NPSHd detallando términos | 2 | 2023 jul, 2025 feb2 |
| 9 | Esquematizar y clasificar perfiles M/S, justificar hipótesis | casi todos | FGV |

---

## 2. Hidrología — definiciones

### Tiempo de concentración (2017 jul, 2023 jul) [Teórico p.~174]
Tiempo de viaje de una partícula de agua que recorre el trayecto
**hidráulicamente (temporalmente) más largo** hasta la salida de la cuenca. Es
el momento en que empieza a llegar la precipitación de **todos** los puntos de
la cuenca. Ese trayecto suele coincidir con el cauce más largo, pero ante la
duda manda la pendiente de los tramos de cabecera.

### Tiempo de encharcamiento (2018 jul, 2019 jul, 2025 feb2) [Teórico §1.4, "Tiempo de encharcamiento"]
Lapso **tp** entre el inicio de la lluvia y el momento en que el agua empieza
a encharcar en la superficie del terreno.

- Solo hay encharcamiento si **i ≥ f potencial** del suelo.
- A partir de tp, con i constante, la infiltración real coincide con la
  potencial, porque la tasa de infiltración es decreciente en el tiempo.

### Hidrograma unitario + hipótesis (2018 feb, 2019 feb2, 2025 feb1) [Resuelto 2019 feb2 y 2025 feb1]
Hidrograma de **escorrentía directa** que produce **una unidad** (1 mm o 1 cm)
de **precipitación efectiva**, uniforme sobre el área de la cuenca y a tasa
constante durante una duración D.

Hipótesis:
1. Pe de intensidad constante dentro de D.
2. Pe uniforme en toda el área.
3. Tiempo base del hidrograma de escorrentía directa constante para un D dado.
4. Ordenadas proporcionales al volumen de escorrentía directa
   (linealidad → superposición).
5. Refleja características de la cuenca que no cambian (invariancia en el tiempo).

### Hipótesis del Método Racional (2023 feb) [Teórico p.176]
1. Intensidad **constante en el tiempo** y **uniforme en el espacio**.
2. El caudal pico depende de la intensidad media durante **tc**: no lo produce
   una lluvia más intensa y corta, durante la cual solo aporta parte de la cuenca.
3. tc es el tiempo que tarda la escorrentía en llegar desde el punto más remoto
   hasta el cierre.
4. **No hay almacenamiento temporario** de agua en la cuenca.

Fórmula: Qmax = C·i·A/360, con Q en m³/s, i en mm/h y A en ha.

### Tormenta de diseño del Racional (2024 dic) [Teórico p.176–177]
Intensidad **constante**, **duración d = tc**, uniforme en el área. La
intensidad sale de la IDF con el Tr fijado y d = tc.

- **No puede ser d < tc**: no aporta toda el área y Q sale menor.
- **No puede ser d > tc**: el área ya es la total y la intensidad baja, porque
  la IDF es decreciente con d.

### ¿La intensidad máxima crece o decrece con la duración? (2017 jul) [Teórico p.177]
**Decrece.** Para un Tr fijo, la intensidad máxima de precipitación disminuye
cuando aumenta la duración de la tormenta (curvas IDF).

### Abstracciones (2016 feb) [Teórico §3.1, precipitación efectiva]
Diferencia entre la precipitación de la tormenta y la precipitación efectiva.
Se componen principalmente de **infiltración, intercepción y almacenamiento
superficial**. En una tormenta, el término dominante es la infiltración.

### Esquema NRCS P = Ia + Fa + Pe y deducción (2017 feb1) [Teórico §3.1.5, NRCS]
- **Ia**, abstracción inicial: lo que se infiltra antes del encharcamiento.
- **Fa**, abstracción continuada: lo retenido después de iniciada la
  escorrentía, siempre ≤ S.
- **Pe**, escorrentía.

Hipótesis de proporcionalidad: **Pe/(P−Ia) = Fa/S**. Se combina con continuidad:
**P = Pe + Ia + Fa**. Despejando Fa de la continuidad y reemplazando:

> Pe = (P − Ia)² / (P − Ia + S), con Ia = 0,2·S y S = 25400/CN − 254 (mm)

### Evapotranspiración (2013 ago) [Teórico p.42–43]
Combinación de **evaporación** (desde el suelo y el agua libre) y
**transpiración** de la vegetación. Factores:

- **Climáticos**: radiación, temperatura del aire, humedad, viento.
- **De cultivo**: tipo, variedad, etapa de desarrollo.
- **Manejo y ambiente**: salinidad, fertilidad, densidad, agua en el suelo.

Definiciones asociadas:

- **ET0/ETP**: cultivo de referencia (pasto de 0,12 m) con agua ilimitada.
- **ETc = Kc·ET0**, con 0,2 < Kc < 1,3.
- **ETR ≤ ETc**: la ET real cae a medida que el suelo se seca.

### Índice de compacidad (Gravelius) (2013 dic) [Teórico p.~17]
Relación entre el perímetro de la cuenca y el perímetro del círculo de igual
área: **Ic = 0,28·P/√A**.

- **Ic = 1** es circular. Cuanto más cerca de 1, más compacta, con tc más
  corto y picos mayores (VERIFICAR esta consecuencia en el teórico).
- Para elegir entre 1,12 / 1,25 / 1,60, medir P y A en la carta, o comparar la
  forma de la cuenca con un círculo: alargada → Ic alto.

### Precipitación media areal (2014 jul) [Teórico p.~33]
- **Media aritmética**: estaciones bien repartidas y terreno llano.
- **Thiessen**: cada punto toma la lluvia del pluviómetro más cercano
  (polígonos por mediatrices) y se pondera por área.
- **Isoyetas**: cuando hay relieve. (VERIFICAR el criterio de elección).

---

## 3. Hidrología — justificar y discutir

### Racional vs NRCS (la pregunta más repetida) [Teórico p.177 y p.~181]
- Diferencia de fondo: la **tormenta de diseño**.
  - **Racional**: intensidad constante, d = tc.
  - **NRCS**: intensidad variable (bloque alterno), d ≈ 2·tc. Por eso exige
    considerar explícitamente la infiltración y su evolución en el tiempo.
- Criterio del curso según tc:
  - **tc ≤ 20 min → Racional.**
  - **tc > 1 h → NRCS** (Racional desaconsejado).
  - **20 min < tc < 1 h → calcular los dos y diseñar con el mayor Q.**
- Racional sirve solo para cuencas pequeñas con tc acotado: solo ahí es
  razonable una lluvia uniforme en el área y constante durante tc.

### ¿Sigue siendo válido el método tras urbanizar? (2018 dic)
Mirar el **nuevo tc** y volver a aplicar el criterio de 20 min / 1 h. Si tc
baja de 20 min, pasa a valer el Racional. VERIFICAR contra la solución oficial
de 2018 dic.

### Urbanización / canalización que reduce tc (2012 dic, 2020 dic, 2024 jul/mar, 2025 feb2, 2026 feb) [Resuelto 2024 jul, coincide con la oficial]
En 2024 jul:

| | Antes | Urbanizado |
|---|---|---|
| tc | 1,23 h | 1,05 h |
| NC ponderado | — | 64,6 |
| Tiempo pico | 2,42 h | 2,04 h |
| Tiempo base | 4,14 h | 3,52 h |
| Volumen de escorrentía | ≈36 500 m³ | ≈41 600 m³ |
| Qmax | — | 9,32 m³/s, sube |

Ese caso confirma lo siguiente:
- **Menor tc**, por mayor velocidad en canales y superficies lisas:
  - Con IDF decreciente, la intensidad de diseño sube.
  - El pico llega antes (menor tp y menor tiempo base).
  - El pico es mayor.
- **Más superficie impermeable**: C mayor en Racional, CN mayor en NRCS. Sube el
  volumen de escorrentía y baja la infiltración.
- Resultado: **hidrograma más alto, más angosto y adelantado.** El volumen solo
  crece si cambian C o CN; con el mismo CN, el volumen de Pe cambia poco y lo
  que cambia es la forma.

### Embalses en la cuenca: ¿tc e intensidad crecen o decrecen? (2013 dic, 2016 dic) — VERIFICAR
- El embalse **retiene y lamina**: aumenta el tiempo de viaje, así que el **tc
  efectivo crece**.
- Con tc mayor, la intensidad de diseño de la IDF **decrece**, y el pico baja y
  se retrasa.
- Además rompe la hipótesis 4 del Racional (sin almacenamiento).

### Cambio de uso forestal → agrícola (2015 feb) — VERIFICAR
- Menos intercepción e infiltración: **CN/C mayor y más volumen**.
- Menor rugosidad: **flujo más rápido, menor tc**.
- **Qmax crece y el tiempo al pico disminuye.**

### Evaporación de embalse / ETc de cítricos (2014 dic) [Teórico p.~45]
- **Evaporación del embalse**: con tanque evaporímetro, Eemb = coeficiente de
  tanque × Etanque.
- **ETc de los cítricos**: Kc × ET0, con el Kc de la etapa del cultivo.
- (VERIFICAR el valor del coeficiente de tanque en el teórico.)

---

## 4. Bombas

### Válvula en la impulsión: efecto en H-Q y NPSH-Q (2014 feb, 2016 feb2) [Teórico §3.3, "Estrangulando una válvula"]
**Al cerrar la válvula:**
- Sube el k de la válvula y la curva de la instalación se hace más empinada.
- El punto de funcionamiento queda con **menor Q y mayor H**.
- En NPSH-Q:
  - El NPSHr baja, porque es creciente con Q.
  - El NPSHd sube, porque con menos Q hay menos pérdidas en la succión.
  - Resultado: **aleja la cavitación**.

**Al abrir la válvula** pasa lo contrario: más Q, más NPSHr y menos NPSHd. Hay
**más riesgo de cavitación**.

**¿Por qué en la impulsión y no en la succión?** Una válvula estrangulada en la
succión agrega pérdida justo antes de la bomba y **baja el NPSHd**, lo que
provoca cavitación. En la impulsión regula el caudal sin tocar el NPSHd. Esto
se deduce de la fórmula de NPSHd; VERIFICAR si el teórico lo dice textual.

### Ecuación de NPSHd (2023 jul, 2025 feb2) [Teórico p.37]
> **NPSHd = HA − zA + patm/γ − pvap/γ**

- **HA**: carga total a la entrada de la bomba, con presión manométrica, igual
  a la carga del tanque de succión menos las pérdidas de la succión.
- **zA**: cota de la bomba.
- **patm/γ**: presión atmosférica del lugar, 10,33 mca a nivel del mar.
- **pvap/γ**: tensión de vapor a la temperatura de operación, 0,24 mca a 20 °C.

Condición para que no cavite: **NPSHd > NPSHr** en el punto de funcionamiento.

- NPSHr depende solo de la bomba y de Q (lo da el fabricante).
- NPSHd depende solo de la instalación y de Q.

### Cavitación: definición y por qué es mala [Teórico p.35–36]
Formación de cavidades de vapor cuando la presión baja hasta la presión de
vapor del líquido. Las burbujas colapsan al llegar a zonas de mayor presión,
con sobrepresiones del orden de 1000 atm, y producen **erosión cavitatoria**.

Es indeseable por tres motivos:
- Esfuerzos alternados en las piezas.
- Caída brusca del caudal.
- Fatiga y destrucción del material.

### Alternativas para evitar la cavitación (2023 jul) [Resuelto 2023 jul, coincide con la oficial]
Todas apuntan a subir el NPSHd:
1. **Bajar la cota de la bomba zA.**
2. **Subir el nivel del tanque de succión**, operando a nivel más alto.
3. **Reducir las pérdidas en la succión**: mayor diámetro D1, menos accesorios
   o tramo más corto.
4. Reducir Q estrangulando en la impulsión (ver la sección de la válvula).

### Temperatura del agua: ¿10 °C o 30 °C? (2025 feb2) [Resuelto, coincide con la oficial]
**30 °C es más riesgosa.** pvap crece con la temperatura, entonces el NPSHd
baja. El punto de funcionamiento no cambia, así que el NPSHr tampoco.

### Si el nivel del tanque sube 5 m, ¿peligro de cavitación? (2013 dic) — razonar con la fórmula
- Si sube el tanque de **succión**: HA sube, NPSHd sube y hay **menos** riesgo.
- Si sube el tanque de **descarga**: la curva de la instalación sube, el punto
  queda con menor Q, el NPSHr baja y las pérdidas de succión bajan. También hay
  **menos** riesgo.
- Leer siempre cuál tanque es.

### Configuración de niveles más comprometida para cavitación (2013 mar)
**Nivel de succión mínimo con nivel de descarga mínimo.** Con eso:
- El NPSHd es el menor, por el nivel de succión mínimo.
- El Q es el mayor, porque el desnivel geométrico es el menor.
- El NPSHr es el mayor.

VERIFICAR contra la solución.

### Serie o paralelo (2015 feb, 2024 mar, 2026 feb) [RESUMEN_TEORICO §C5]
- **Paralelo** cuando falta **caudal**: Q se suma a igual H. Conviene con una
  instalación "plana" (pérdidas chicas frente al desnivel).
- **Serie** cuando falta **altura**: H se suma a igual Q. Conviene con una
  instalación empinada o un desnivel grande que una sola bomba no alcanza.
- Potencia:
  - En paralelo, P_sist = Σ γ·Qi·H/ηi.
  - En serie, P_sist = Σ γ·Q·Hi/ηi.
  - En ambos casos es la suma de las potencias de cada bomba.

### Alternativa más conveniente en energía (2010 dic, 2012 abr, 2014 feb, 2016 dic)
Comparar la **energía**, no la potencia:

> E = P·t = γ·Q·H·t/η = γ·V·H/η, para un volumen V fijo

- Gana la alternativa con **menor H/η por m³ bombeado**.
- Dos bombas menos tiempo no ahorran energía por sí mismas. Gana la que opera
  con menos pérdidas (menor H) y mejor rendimiento.
- Con un diámetro mayor bajan las pérdidas y baja H.

### Gráfico esquemático NPSH-Q (2020 jul)
- NPSHd es **decreciente** con Q, porque aumentan las pérdidas de succión.
- NPSHr es **creciente** con Q.
- La bomba cavita a la derecha del cruce. El Q del punto de funcionamiento
  tiene que quedar a la izquierda.

---

## 5. Hidráulica (canales, compuertas, alcantarillas)

### Manning desde Darcy + Nikuradse: n en función de ks (2013 mar) — VERIFICAR fórmula
Partir de **J = f·U²/(8gR)** (Darcy con D = 4R) y comparar con Manning
**U = R^(2/3)·J^(1/2)/n**. En **turbulento rugoso** (Nikuradse), f depende solo
de ks/R. Si se aproxima f ∝ (ks/R)^(1/3), queda:

> **n ∝ ks^(1/6)** (Strickler), independiente de R y de U

**Rango de aplicación**: flujo turbulento rugoso, es decir Re alto, donde f no
depende de Re. El teórico solo dice "Manning para fricción en turbulento rugoso"
[Teórico p.~ FGV]. La constante y la deducción completa **no las encontré** en
el texto extraído: VERIFICAR en clase o en el formulómetro.

### Secciones de tensión rasante máxima y mínima (2015 feb) [RESUMEN_TEORICO §A6]
> τ0 = γ·R·Sf

- Es **máxima donde la velocidad es máxima**: tirante mínimo, Sf máxima. Por
  ejemplo el pie de compuerta en régimen supercrítico, o la sección crítica de
  una caída libre.
- Es **mínima en el tirante máximo** del perfil, por ejemplo el remanso M1
  junto al embalse.

### Erosión aguas abajo de compuerta (2013 feb, 2017 dic)
- Proteger el tramo con **flujo supercrítico**, desde la vena contracta hasta
  el **resalto**, y la zona del propio resalto. Ahí la velocidad y τ0 son
  máximas.
- Para eso hay que calcular la posición del resalto (tirantes conjugados + FGV
  desde ambos lados).

### Potencia disipada en un resalto (2011 feb)
> ΔE = (y2 − y1)³ / (4·y1·y2) y P = γ·Q·ΔE

Esto vale para canal rectangular; VERIFICAR contra el formulómetro.

### Tipo de funcionamiento de alcantarilla (2019 feb) [RESUMEN_TEORICO §D1]
Clasificación de Bodhaine, tipos 1 a 6. Se decide así:

- Por si la entrada está sumergida (HW/D > 1,2–1,5).
- Por si la salida está sumergida.
- Por si la pendiente es mayor o menor que la crítica: control en la entrada
  (crítico) o en la salida.

Ver la tabla en `RESUMEN_TEORICO.md` §D1.

### Perfiles FGV (casi todos los exámenes)
- **Clasificar el canal**: M si yn > yc; S si yn < yc.
- **Ubicar los controles**:
  - Lago o embalse: fija el nivel.
  - Caída libre: yc.
  - Compuerta.
  - Cambio de pendiente.
- **Integrar**:
  - Desde aguas abajo en régimen subcrítico.
  - Desde aguas arriba en régimen supercrítico.
- **Resalto**: donde coinciden los conjugados.
- **Hipótesis a declarar**:
  - Flujo permanente y gradualmente variado.
  - Presión hidrostática.
  - Pendiente pequeña.
  - Pérdidas por Manning, como en flujo uniforme.
  - Canal prismático.
  - En la entrada desde un lago, energía conservada (pérdida de entrada despreciable).

---

## Pendientes / cómo verificar
- Todo lo marcado **VERIFICAR** es razonamiento mío y no lo leí en el
  material del curso. Las respuestas de urbanización y embalse son las más
  preguntadas: conviene contrastarlas contra las soluciones oficiales
  manuscritas de 2020 dic, 2024 jul y 2026 feb, en las páginas finales de cada
  PDF.
- **La deducción de Manning–Strickler no está en el teórico extraído.**

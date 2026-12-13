---
title: HHA — traspaso para continuar con otro LLM
tags: [hha, octave, traspaso, examen]
source: sesión de Claude Code, estado al 2026-12-13
---

# Traspaso HHA: continuar con otro LLM

Este archivo alcanza para retomar el trabajo sin haber visto la conversación original.
Orden de uso: pegá el prompt de la sección 1, adjuntá lo de la sección 2 y hacé tu pedido.

## 1. Prompt para pegar al otro LLM

```text
Vas a continuar un trabajo ya empezado sobre la materia HHA (Hidrología e Hidráulica
Aplicada, FING, Uruguay). Te adjunto CONTINUAR_CON_OTRO_LLM.md, que tiene el estado, las
rutas de los archivos, los comandos y los puntos sin verificar. Leelo entero antes de
responder y después leé CASOS_MANUALES.md y LEEME.md.

Reglas:
1. Hablame en español rioplatense, técnico y directo, sin preámbulos ni elogios.
2. Soy ingeniero civil, no programador: si me das código, decime archivo, carpeta, bloque
   exacto y orden de los pasos.
3. Las fórmulas salen del formulario, del teórico o de los scripts del curso, no de memoria.
   Citá de dónde sale cada una. Si no la pudiste leer, decilo.
4. No digas que corriste o verificaste algo si no lo hiciste. Marcá con VERIFICAR todo
   número que yo tenga que contrastar.
5. Los scripts originales de "optimizado claude\octave\" NO se tocan. Los cambios van en
   "optimizado claude\octave_completo\".
6. Formato de un ejercicio: datos / procedimiento / resultado, con unidades.
7. Si te hago una pregunta, contestala y pará ahí. No hagas cambios que no pedí.
8. Preguntame antes de borrar archivos que no creaste o de hacer push --force o
   reset --hard. La rama main no se toca.

Si no tenés acceso a mi disco, pedime los archivos que te falten; no supongas su contenido.
Confirmame en tres líneas qué entendiste y esperá mi pedido.
```

## 2. Qué adjuntar

Si el otro LLM **lee el disco** (Codex, Gemini CLI, Cursor…): abrilo en
`C:\Users\User\Desktop\01-CLAUDE\HHA CLAUDE` y pasale este archivo.

Si es un **chat web**, adjuntá según lo que le vayas a pedir:

| Para qué | Archivos |
|---|---|
| Siempre | este archivo, `CASOS_MANUALES.md`, `LEEME.md` |
| Canales, compuertas, lagos | `octave_completo\FGV.m` y los 6 archivos de `octave_completo\motores\` |
| Alcantarillas | `octave_completo\Alcantarilla.m` |
| Bombas | `octave_completo\Bombas.m` |
| Hidrología | `EventosExtremos_HHA.xlsx` y `COMO_USAR_EVENTOS_EXTREMOS.md` |
| Resolver un examen | el PDF de la letra, `01_Formulometro2025.pdf` y, si existe, su `RESOLUCION.md` |
| Modificar los scripts | además `correr.py` y `hha_octave_regresion.py` (sección 4.6) |

Un chat web normalmente no puede correr estos scripts: los corrés vos en Octave y le pegás la salida.

## 3. Qué se pidió y qué está hecho

**Pedido:** explicar cómo se resolvieron los casos que los códigos no hacían solos, buscar en todos los
exámenes qué casos exigen una pasada manual, y hacer una copia de los 3 códigos que contemple todos los
casos preguntados.

**Entregado:**

- `CASOS_MANUALES.md`: recetas manuales, catálogo de casos por examen, pruebas y guía de variables.
- `octave_completo\`: copia extendida de `FGV.m`, `Alcantarilla.m` y `Bombas.m`.
- `octave\` quedó sin cambios.

La copia **no cubre absolutamente todo**: lo que falta está en la sección 7.

**Git:** rama `claude/resueltos-hha`, remoto `https://github.com/nachoosuarez/HHA-preparaci-n-ex-men`
(repo **público**: no subir datos personales).

| Commit | Contenido |
|---|---|
| `cb52755` | resultado de 2022 julio P3 |
| `15df113` | `octave_completo\` y catálogo |
| `f07300f` | prueba con el examen de febrero 2026 |
| `fa5d5eb` | los tres supercódigos |
| `a45feb9` | planilla, scripts y LEEME |

## 4. Dónde está cada archivo

### 4.1 Carpeta principal (en git)

Raíz: `C:\Users\User\Desktop\01-CLAUDE\HHA CLAUDE\optimizado claude\`

| Ruta completa | Qué es |
|---|---|
| `C:\Users\User\Desktop\01-CLAUDE\HHA CLAUDE\optimizado claude\CONTINUAR_CON_OTRO_LLM.md` | este archivo |
| `C:\Users\User\Desktop\01-CLAUDE\HHA CLAUDE\optimizado claude\CASOS_MANUALES.md` | recetas, catálogo y variables. **Leer primero** |
| `C:\Users\User\Desktop\01-CLAUDE\HHA CLAUDE\optimizado claude\LEEME.md` | mapa "te piden → qué cargás". No menciona `octave_completo\` |
| `C:\Users\User\Desktop\01-CLAUDE\HHA CLAUDE\optimizado claude\PRUEBA_CON_EXAMEN.md` | prueba completa con febrero 2026 |
| `C:\Users\User\Desktop\01-CLAUDE\HHA CLAUDE\optimizado claude\EventosExtremos_HHA.xlsx` | planilla de hidrología, 9 hojas |
| `C:\Users\User\Desktop\01-CLAUDE\HHA CLAUDE\optimizado claude\prueba_2026feb` | salidas `.txt` y `.png` de esa prueba. Su `correr.py` es una versión **vieja** |

### 4.2 Scripts extendidos: acá se trabaja (en git)

| Ruta completa | Qué hace |
|---|---|
| `C:\Users\User\Desktop\01-CLAUDE\HHA CLAUDE\optimizado claude\octave_completo\FGV.m` | canales: detecta el caso y llama al motor |
| `C:\Users\User\Desktop\01-CLAUDE\HHA CLAUDE\optimizado claude\octave_completo\Alcantarilla.m` | alcantarillas Tipo 1 y 2 |
| `C:\Users\User\Desktop\01-CLAUDE\HHA CLAUDE\optimizado claude\octave_completo\Bombas.m` | bombeo, cavitación, punto de funcionamiento |
| `C:\Users\User\Desktop\01-CLAUDE\HHA CLAUDE\optimizado claude\octave_completo\motores\fun_trapecio.m` | funciones comunes (tirantes, energía, momento, perfil) |
| `C:\Users\User\Desktop\01-CLAUDE\HHA CLAUDE\optimizado claude\octave_completo\motores\motor_canal.m` | canal sin compuerta |
| `C:\Users\User\Desktop\01-CLAUDE\HHA CLAUDE\optimizado claude\octave_completo\motores\motor_circular.m` | canal circular |
| `C:\Users\User\Desktop\01-CLAUDE\HHA CLAUDE\optimizado claude\octave_completo\motores\motor_compuerta.m` | canal con compuerta |
| `C:\Users\User\Desktop\01-CLAUDE\HHA CLAUDE\optimizado claude\octave_completo\motores\motor_dos_lagos.m` | canal entre lagos, Q incógnita |
| `C:\Users\User\Desktop\01-CLAUDE\HHA CLAUDE\optimizado claude\octave_completo\motores\motor_tramos.m` | tramos y escalones (solo existe en esta copia) |

### 4.3 Scripts originales: no tocar (en git)

- `C:\Users\User\Desktop\01-CLAUDE\HHA CLAUDE\optimizado claude\octave\FGV.m`
- `C:\Users\User\Desktop\01-CLAUDE\HHA CLAUDE\optimizado claude\octave\Alcantarilla.m`
- `C:\Users\User\Desktop\01-CLAUDE\HHA CLAUDE\optimizado claude\octave\Bombas.m`
- `C:\Users\User\Desktop\01-CLAUDE\HHA CLAUDE\optimizado claude\octave\motores` (los mismos motores, sin `motor_tramos.m`)

### 4.4 Exámenes y resoluciones (en git)

- Letras y soluciones en PDF, 2008–2026: `C:\Users\User\Desktop\01-CLAUDE\HHA CLAUDE\EXAMENES`
- Febrero 2026, letra y soluciones oficiales: `C:\Users\User\Desktop\01-CLAUDE\HHA CLAUDE\EXAMENES\2026 Febrero`
- Resoluciones: `C:\Users\User\Desktop\01-CLAUDE\HHA CLAUDE\resueltos\<examen>\RESOLUCION.md`

Hay 24 carpetas `<examen>`; los nombres van tal cual, con espacios y guiones bajos:

| Año | Carpetas |
|---|---|
| 2018 | `2018 Marzo` (incompleto), `2018 Julio`, `2018 diciembre` (ej. 2 sin cerrar) |
| 2019 | `2019 febrero`, `2019 febrero 2`, `2019 julio`, `2019 Diciembre` |
| 2020 | `2020 febrero`, `2020 feb 2`, `2020 Julio`, `2020 Diciembre` |
| 2022 | `2022 Julio`, `2022 diciembre` |
| 2023 | `2023 Febrero`, `2023 febrero_2`, `2023 Julio`, `2023 diciembre` |
| 2024 | `2024 febrero`, `2024 marzo`, `2024 Julio`, `2024 diciembre` |
| 2025 | `2025_FEBRERO 1`, `2025_FEBRERO 2` |
| 2026 | `2026 Febrero` |

### 4.5 Teórico y material del curso

| Ruta completa | Qué es |
|---|---|
| `C:\Users\User\Desktop\01-CLAUDE\HHA CLAUDE\Teorico, resumen y formulometro\01_Formulometro2025.pdf` | formulario. Fuente principal de fórmulas |
| `C:\Users\User\Desktop\01-CLAUDE\HHA CLAUDE\Teorico, resumen y formulometro\Teórico HHA.pdf` | teórico |
| `C:\Users\User\Desktop\01-CLAUDE\HHA CLAUDE\Teorico, resumen y formulometro\Teórico HHA LU.pdf` | teórico, 157 MB. **No está en git** |
| `C:\Users\User\Desktop\01-CLAUDE\HHA CLAUDE\RESUMEN EXAMEN\Teorico\RESUMEN_TEORICO.md` | resumen teórico |
| `C:\Users\User\Desktop\01-CLAUDE\HHA CLAUDE\RESUMEN EXAMEN\Teorico\COMO_USAR_EVENTOS_EXTREMOS.md` | guía de la planilla |
| `C:\Users\User\Desktop\01-CLAUDE\HHA CLAUDE\RESUMEN EXAMEN\Codigos` | códigos anteriores, por tema, con `README.md` |
| `C:\Users\User\Desktop\01-CLAUDE\HHA CLAUDE\Scripts\01_SCRIPTS` | scripts originales del curso y `Eventos extremos.xlsx` |

**Los dos PDF del teórico:** en el nombre real la "ó" está guardada como "o" más una tilde aparte, así que la ruta
copiada de la tabla da "no existe". Abrilos desde el Explorador o ubicalos con comodín:

```powershell
Get-ChildItem "C:\Users\User\Desktop\01-CLAUDE\HHA CLAUDE\Teorico, resumen y formulometro\*HHA*.pdf"
```

`C:\Users\User\Desktop\01-CLAUDE\HHA CLAUDE\Soluciones de exámenes` está **vacía**: no sirve como fuente.

### 4.6 Pruebas y herramientas: solo en esta PC, fuera de git

| Ruta completa | Qué es |
|---|---|
| `C:\Users\User\Desktop\01-CLAUDE\CLAUDE TOOLS\temp\prueba_examen_2026feb\correr.py` | corredor de casos **actual**, con `--completo` |
| `C:\Users\User\Desktop\01-CLAUDE\CLAUDE TOOLS\scripts-python\hha_octave_regresion.py` | regresión de los scripts originales |
| `C:\Users\User\Desktop\01-CLAUDE\CLAUDE TOOLS\temp\hha_regresion` | salidas de la regresión: `baseline`, `nuevo` y logs |
| `C:\Users\User\Desktop\01-CLAUDE\CLAUDE TOOLS\temp\hha_barrido` | fichas del barrido: `grupo_1.md`, `grupo_2.md`, `grupo_3.md`, `bombas_datos.md` |
| `C:\Users\User\Desktop\01-CLAUDE\CLAUDE TOOLS\temp\hha_verif_motor_canal.py` | verificación de `motor_canal` |
| `C:\Users\User\Desktop\01-CLAUDE\CLAUDE TOOLS\temp\test_bombas_casos.py` | pruebas de bombas |
| `C:\Users\User\Desktop\01-CLAUDE\CLAUDE TOOLS\scripts-python\gen_eventos_extremos_hha.py` | genera la planilla |
| `C:\Users\User\Desktop\01-CLAUDE\CLAUDE TOOLS\scripts-python\verif_eventos_extremos_hha.py` | verifica la planilla |

Ojo: `temp\` es una carpeta descartable. Si se limpia, se pierde el `correr.py` actual.

Octave: `C:\Octave\Octave-5.2.0\mingw64\bin\octave-cli.exe` (versión 5.2, no está en el PATH).

## 5. Cómo se corre

### A mano, como en el examen

1. Abrí en Octave `FGV.m`, `Alcantarilla.m` o `Bombas.m` de `octave_completo\`.
2. Editá **solo** el bloque `%% ===== EDITAR ACA =====`. Lo que la letra no da va en `[]`.
3. F5. Primero imprime `CASO DETECTADO: ...`: confirmá que sea el de la letra.
4. Leé el bloque `RESULTADOS A ENTREGAR`.

`FGV.m` necesita la carpeta `motores\` al lado.

### Un caso de prueba ya cargado (PowerShell)

```powershell
$env:PYTHONIOENCODING = "utf-8"
```

```powershell
Set-Location "C:\Users\User\Desktop\01-CLAUDE\CLAUDE TOOLS\temp\prueba_examen_2026feb"
```

```powershell
python correr.py --completo tr24jul
```

- Sin argumentos lista los casos. Sin `--completo` usa los originales.
- Deja `<caso>.txt` y `<caso>.png` en esa carpeta y pisa los anteriores.
- Algunos casos de febrero 2026 piden datos extra como `CLAVE=valor`, por ejemplo `QQ=19.601`.
- `tr19jul_p2` y `tr22jul_p3` tardan 222 s y 333 s: no están colgados.

### Regresión de los originales

```powershell
python "C:\Users\User\Desktop\01-CLAUDE\CLAUDE TOOLS\scripts-python\hha_octave_regresion.py" nuevo
```

```powershell
python "C:\Users\User\Desktop\01-CLAUDE\CLAUDE TOOLS\scripts-python\hha_octave_regresion.py" diff
```

Tiene que dar 22/22 IGUAL. No corras `baseline`: pisa la referencia.

## 6. Cómo detecta el caso y qué variables usa

La guía completa está en `CASOS_MANUALES.md` y en los comentarios de cada script.

**FGV.m**, en este orden:

| Si cargás | Resuelve |
|---|---|
| `TRAMOS` o `ESCALONES` | tramos con distinta S0, n o b, y escalones |
| `D` | canal circular |
| `Q=[]` | Q incógnita entre lagos |
| `Q=[]` y `A_COMPUERTA` | Q incógnita con compuerta |
| `A_COMPUERTA` número, `'min'` (con `TAU_MAX`) o `'y'` (con `Y_ARRIBA=[d y]`) | compuerta con abertura dato, mínima o por tirante aguas arriba |
| nada de lo anterior | canal sin compuerta |

- `m=0` es rectangular. `L=[]` es canal muy largo. `L` con `H_LAGO_B=[]` es caída libre.
- `TRAMOS=[L S0 n b m dz_inicio]`, una fila por tramo. `ESCALONES=[x altura]`.
- `X_PEDIDO`: tirantes en esas x. `X_RESALTO`: busca el nivel del lago B que pone ahí el resalto.
- x=0 en la compuerta o el inicio; crece hacia aguas abajo.
- **Compuerta con tramos o escalones:** funciona si Q es dato y `A_COMPUERTA` es un número. El encabezado de
  `FGV.m` (línea 45) dice que no lo cubre: quedó desactualizado.

**Alcantarilla.m:** con `Q` da y1; con `Q=[]` y `Y1` da Q. Circular con `D`; rectangular con `B_alc` y
`H_alc`. `H4=[]` calcula el tirante normal del canal aguas abajo. Usa g = 9,8 por defecto.

**Bombas.m:** Q en m³/s, presiones en kPa, rendimiento en %. `Q_OBJETIVO` + `INCOGNITA` busca el parámetro que
da ese caudal; `LIMITE_CAV` busca el límite por cavitación. Si `ks` o `ki` ya incluyen todas las pérdidas,
poné `K_SAL=0`.

**Criterios que cambian decimales:** los exámenes mezclan g = 9,8 y 9,81. Usá el de la letra.

### Las cinco recetas manuales

1. **Q incógnita:** suponer Q, calcular el perfil y ajustar hasta cumplir el nivel del lago.
2. **Escalón:** Dmax = E1 − Ec. Si Δz > Dmax, el escalón controla y E1 = Ec + Δz.
3. **Resalto:** donde el conjugado del perfil supercrítico iguala al subcrítico.
4. **Nivel límite del lago B:** iterar el nivel hasta que el resalto caiga en la x pedida.
5. **Bombas con un parámetro libre:** iterarlo recalculando cada vez el punto de funcionamiento.

## 7. Qué falta o sigue manual

- **Hidrología:** planilla o a mano. Inversión del período de retorno, condición de humedad AMC, NC desde la lluvia
  efectiva, Horton, tc por tramos, NC o C ponderado, riego y duración sobre un umbral.
- **Preguntas teóricas.**
- **Alcantarillas Tipo 3 a 6.** El script avisa si y1/D < 1,5 y asume alcantarilla larga.
- **Canales:** circular con compuerta o con Q incógnita, estrechamiento local, y x donde τ alcanza el máximo (2025 feb 1).
- **Bombas:** ramas distintas o depósitos a distinta cota, y presión mínima en un punto intermedio (2025 feb 1).
- **Bombas sin caso de prueba:** 2019 feb 2 (tanque presurizado con descarga libre) y 2020 jul (z1 mínimo con 3 bombas).
- **Exámenes:** 2008–2017 sin resolver.

## 8. Qué está verificado y qué no

La última corrida completa fue el **2026-12-03**. Para armar este traspaso (2026-12-13) solo se volvió a correr
`tr24jul`, que dio lo mismo (Dmax = 0,2720 m; y1 = 4,5834 m).

**Regresión de los originales:** 22/22 iguales. El 2026-12-13 se repitió solo la comparación (`diff`) sobre las salidas
ya guardadas.

**Coinciden con la solución oficial:**

| Caso | Script | Oficial |
|---|---|---|
| 2026 feb, abertura de compuerta | 0,5477 m | 0,5478 m |
| 2026 feb, tirante en la compuerta | 2,2693 m | 2,2694 m |
| 2026 feb, bombas (`b26_p2`) | 284,9 kPa | 2,85·10⁵ Pa |
| 2026 feb, bombas (`b26_lim`) | 256,4 kPa | 2,56·10⁵ Pa |
| 2020 feb, bombas | −70,93 kPa | −70,5 kPa |

**Coinciden con `RESOLUCION.md`, que no es la solución oficial:**

| Caso | Script | Resolución |
|---|---|---|
| 2025 feb 2 P2, escalón máximo | 0,1222 m | 0,1223 m |
| 2019 jul P2, nivel del lago B | 2,3568 m | 2,354 m |
| 2022 jul P3, nivel del lago B | 1,6524 m | ≈1,65 m |
| 2024 jul, cota zB | 16,974 m | 16,97 m |

En `CASOS_MANUALES.md` otros casos figuran como "md ✔" **sin el número de referencia anotado**: 2024 feb,
2024 jul (canal), 2019 jul P1, 2022 jul P2, 2023 dic, 2024 dic, 2025 feb 2 (bombas) y 2020 feb 2 P2. No los
tomes como contrastados contra la solución oficial.

**VERIFICAR: diferencias abiertas**

| Caso | Script | Referencia |
|---|---|---|
| 2025 feb 2 P3, posición del resalto | 10,87 | resolución 10,73 |
| 2024 mar, bombas, Ls | 62,34 | 61,7 |
| 2024 feb, bombas, ks | 4,454 | resolución 4,483; oficial 4,5 |
| 2023 jul, bombas, H | 20,65 | resolución 20,47; oficial 21,1 |
| 2018 dic, bombas, z2 | 1,568 | resolución 1,57; oficial 1,66 (deja Q fijo) |
| 2020 feb 2 P3, Q | 10,91 | resolución 10,6–10,9 |
| 2018 jul, bombas | Q 200,4 L/s; H 28,97 | sin oficial legible |
| 2023 dic, bombas independientes | 213,7 L/s | sin referencia |
| 2018 dic, compuerta, Q | 4,1532 | sin recontrastar |
| Potencia disipada, `fgv_p2` y `cmp18dic` | 2,00 y 3,29 kW | sin recontrastar |

**VERIFICAR: posibles errores en resoluciones ya escritas**

- `2019 febrero 2`: y2 = 1,82 debería ser 1,9209.
- `2020 Diciembre`: potencia disipada, 57,05 contra 53,96.

**VERIFICAR: otros puntos**

- 2019 feb, bombas en serie: NPSHd 9,00 contra ≈8,5 oficial.
- Radio hidráulico de la celda rectangular llena: hay tres valores, 2,412, 2,370 y 2,40.
- Conversión a NC(III) y umbrales de AMC: contrastar con el formulario.

## 9. Trampas conocidas

- **`correr.py`:** la versión buena es la de `CLAUDE TOOLS\temp\`, no la de `prueba_2026feb\`.
- **`perfil()`** puede devolver `ie` vacío aunque el evento haya ocurrido. Usar `llego_a()`, como `motor_canal.m`.
- **`PERFIL_RAPIDO`** es una pasada gruesa, solo para el barrido de `X_RESALTO`. El resultado final va con perfil fino.
- **Archivos de Octave:** empiezan con `1;` y definen las funciones antes de usarlas. No sacar esa línea.
- **Gráficos sin ventana:** `graphics_toolkit('gnuplot')`, `defaultfigurevisible` en `off` y `print`.
- **Heredocs y `sed` en Git Bash** rompen las barras invertidas. Editar con un editor.
- **Obsoletos, no usar:** `gen_fgv_rectangular_hha.py` y `gen_fgv_rectangular_hha_bloque.m`.

## 10. Cómo seguir

**Para resolver un examen o un ejercicio:**

1. Leé la letra y buscá el caso en `CASOS_MANUALES.md`.
2. Dame el bloque EDITAR ACA completo, listo para pegar, y decime en qué archivo va.
3. Compará el resultado con la solución oficial si existe. Si no existe, decilo.

**Para modificar un script:**

1. Cambiá solo `octave_completo\`.
2. Agregá el caso al diccionario `CASOS` de `correr.py` (o a `BOMB_EXT` si es de bombas).
3. Corré el caso nuevo y los que usan el mismo motor. Si algo cambió, explicá por qué.
4. Actualizá `CASOS_MANUALES.md`.
5. Commit y push a `claude/resueltos-hha`.

No quedó ninguna tarea a medias. Las secciones 7 y 8 son una lista de faltantes, no un pedido: el próximo paso
lo define Nacho.

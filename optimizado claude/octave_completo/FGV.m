% =========================================================================
%  FGV.m   -   SUPERCODIGO DE FLUJO GRADUALMENTE VARIADO (canales)
%  Cargas los datos de la letra en EDITAR ACA, lo que no te dan va en [],
%  y el script SOLO detecta que caso es, lo imprime y te da el resultado.
% =========================================================================
%
%  COMO DETECTA EL CASO (en este orden)
%    TRAMOS o ESCALONES cargados ... canal de VARIOS TRAMOS y/o con ESCALON
%                                    (Q dato, o Q = [] con H_LAGO_A). Ahogamiento
%                                    del escalon, Dmax, fuerza, resalto, Pdis,
%                                    X_RESALTO -> H_LAGO_B, X_PEDIDO -> y(x)
%    D cargado ..................... colector CIRCULAR
%    Q = [] ........................ canal entre DOS LAGOS (Q incognita):
%                                    precisa H_LAGO_A y L; H_LAGO_B = [] -> descarga libre
%    Q = [] + A_COMPUERTA .......... compuerta con Q INCOGNITA: lago A (H_LAGO_A)
%                                    a L_ARRIBA m aguas arriba de la compuerta
%    A_COMPUERTA cargado ........... canal con COMPUERTA de fondo en x = 0
%                                    (A_COMPUERTA = 'min' + TAU_MAX -> abertura minima)
%                                    (A_COMPUERTA = 'y' + Y_ARRIBA -> abertura que
%                                     deja un tirante pedido aguas arriba)
%                                    X_PEDIDO -> y(x), x < 0 aguas arriba
%    nada de lo anterior ........... canal SIN compuerta (Q dato)
%    m = 0 o [] .................... seccion rectangular (agrega formulas cerradas)
%    m > 0 ......................... seccion trapezoidal
%
%  CONTROL DE AGUAS ABAJO (sale de L y H_LAGO_B, no hay que elegirlo)
%    L = []                     canal MUY LARGO: aguas abajo se recupera yn
%    L cargado, H_LAGO_B = []   el canal termina en CAIDA LIBRE a L metros
%    L y H_LAGO_B cargados      el canal termina en un LAGO de tirante H_LAGO_B
%                               (medido sobre el fondo del canal en x = L)
%    En circular, H_LAGO_B = tirante conocido al final (x = L). Para un tirante
%    conocido en otro punto, cargar X_CTRL e Y_CTRL (opcionales, abajo).
%
%  QUE TE DA
%    Siempre: yc, yn, tipo de canal (M / S / H-A) y grafico del perfil.
%    Compuerta: y1 aguas arriba, curva, descarga libre/ahogada, resalto,
%      fuerza sobre la compuerta, potencia disipada, a_max libre, a_min (TAU_MAX).
%    Sin compuerta: curva desde el control, donde llega a yn, tirante al
%      inicio del canal, resalto si el canal es S y el lago lo ahoga.
%    Dos lagos: Q, perfil, tramos que erosionan (TAU_MAX).
%    Circular: yc, yn, llenado, perfil y resalto si lo hay.
%
%  NO CUBRE
%    - circular con compuerta o con Q incognita
%    - compuerta combinada con tramos/escalones
%    - estrechamiento local (cambio de b sin largo): usar a mano las funciones
%      que quedan cargadas (Esp, alterno, Mom, conjugado, tau ...).
%
%  COMO CORRER
%    Octave: abrir este archivo y F5 (o escribir  FGV  en la consola parado
%    en esta carpeta). Editar SOLO el bloque EDITAR ACA. La carpeta motores\
%    tiene que estar al lado de este archivo.
%
%  Convenciones: x = 0 en la compuerta / inicio del canal, x crece aguas
%  abajo. Energia E = y + Q^2/(2 g A^2). Momento M = yG*A + Q^2/(g A).
%  Sf por Manning. Fuerza F = gamma*(M1 - M2).
% =========================================================================
1;
clear; clc; close all;

%% ============================ EDITAR ACA ================================
Q   = 22;        % caudal (m3/s)                   [] -> Q incognita (dos lagos)
b   = 2.4;       % ancho de fondo (m)
m   = 2;         % talud m:1 (horizontal:vertical)  0 o [] -> rectangular
D   = [];        % diametro (m)                     cargado -> circular
S0  = 0.0005;    % pendiente de fondo (m/m)
n   = 0.016;     % coeficiente de Manning
g   = 9.81;      % gravedad (ojo: algunas soluciones oficiales usan 9.8)

A_COMPUERTA = 0.85;  % abertura de la compuerta (m). [] = no hay. 'min' = a_min por TAU_MAX
                     %   'y' = abertura que deja el tirante Y_ARRIBA aguas arriba
TAU_MAX     = [];    % tension rasante admisible (Pa). [] = no calcular
Y_ARRIBA    = [];    % [d y]: tirante y pedido a d metros aguas arriba de la compuerta
L_ARRIBA    = 20000; % compuerta: largo del canal aguas arriba (lago A ahi si Q = [])

L        = 500;  % largo del canal / distancia al control de aguas abajo (m). [] = muy largo
H_LAGO_A = [];   % nivel del lago de AGUAS ARRIBA sobre el fondo en x = 0 (solo dos lagos)
H_LAGO_B = [];   % nivel del lago de AGUAS ABAJO sobre el fondo en x = L.  [] = no hay lago

% --- tramos en serie / escalones (cargar alguno -> motor de TRAMOS) ---
TRAMOS    = [];  % una fila por tramo, aguas arriba primero: [L S0 n b m dz_inicio]
                 %   dz_inicio = salto del fondo al empezar ese tramo (+ sube, - baja)
                 %   [] = un solo tramo con L, S0, n, b, m de arriba
ESCALONES = [];  % escalon/relleno local: una fila [x altura] (E1 = E2 + altura)
X_PEDIDO  = [];  % x (vector) donde la letra pide el tirante: y(x)
X_RESALTO = [];  % x donde se quiere el resalto -> busca H_LAGO_B (solo tramos)

% --- opcionales (dejar como estan si no hacen falta) ---
X_CTRL = [];  Y_CTRL = [];  % circular: tirante conocido Y_CTRL en x = X_CTRL
TOL_YN = 0.01;              % "llego a yn" cuando |y - yn| / yn < 1 %
GUARDAR_PNG = '';           % ej. 'perfil.png' para guardar el grafico; '' = no guardar
%% ========================================================================


%% ============================ DETECTOR ==================================
AQUI = fileparts(mfilename('fullpath'));  if isempty(AQUI), AQUI = pwd; end
MOTORES = fullfile(AQUI, 'motores');
if ~exist(MOTORES, 'dir'), error('No encuentro la carpeta motores en %s', AQUI); end
if ~exist('L_ARRIBA','var'), L_ARRIBA = 20000; end   % compuerta: cuanto mirar aguas arriba (m)
if isempty(m), m = 0; end
hayA = ~isempty(A_COMPUERTA);
if m == 0, secc = 'rectangular'; else secc = 'trapezoidal'; end

if ~exist('TRAMOS','var'),    TRAMOS = [];    end
if ~exist('ESCALONES','var'), ESCALONES = []; end
if ~exist('X_PEDIDO','var'),  X_PEDIDO = [];  end
if ~exist('X_RESALTO','var'), X_RESALTO = []; end
if ~exist('Y_ARRIBA','var'),  Y_ARRIBA = [];  end

if ~isempty(TRAMOS) || ~isempty(ESCALONES)
  % ------------------------ TRAMOS / ESCALONES ----------------------------
  if ~isempty(D), error('Tramos/escalones en colector circular: no esta cubierto.'); end
  if hayA && (isempty(Q) || ischar(A_COMPUERTA))
    error('Tramos/escalones con compuerta: Q tiene que ser dato y A_COMPUERTA un numero (compuerta en x = 0).');
  end
  if isempty(Q) && isempty(H_LAGO_A), error('Q = [] (incognita): carga H_LAGO_A.'); end
  partes = {};
  if ~isempty(TRAMOS),    partes{end+1} = sprintf('%d TRAMOS en serie', rows(TRAMOS)); end
  if ~isempty(ESCALONES), partes{end+1} = sprintf('%d ESCALON(ES) local(es)', rows(ESCALONES)); end
  caso = ['CANAL con ' strjoin(partes, ' y ')];
  if hayA, caso = [caso sprintf(', COMPUERTA a = %.3f m en x = 0', A_COMPUERTA)]; end
  if isempty(Q), caso = [caso ', Q incognita (lago A)']; end
  if isempty(TRAMOS) && isempty(L), caso = [caso ', canal MUY LARGO (L = [])'];
  elseif ischar(H_LAGO_B), caso = [caso ', canal muy largo al final (yn)'];
  elseif isempty(H_LAGO_B), caso = [caso ', caida libre al final']; else caso = [caso ', lago B al final']; end
  porque = 'cargaste TRAMOS y/o ESCALONES';
  motor = 'motor_tramos.m';

elseif ~isempty(D)
  % ---------------------------- CIRCULAR ---------------------------------
  if isempty(Q), error('Colector circular con Q incognita: no esta cubierto.'); end
  if hayA,       error('Colector circular con compuerta: no esta cubierto.'); end
  if isempty(L), error('Circular: carga L (largo del colector, m).'); end
  d = D;
  if ~isempty(H_LAGO_B)
    CONTROL = 'tirante';  X_CTRL = L;  Y_CTRL = H_LAGO_B;
    caso = sprintf('COLECTOR CIRCULAR con tirante %.3f m al final (x = L)', H_LAGO_B);
    porque = 'cargaste D y H_LAGO_B';
  elseif ~isempty(Y_CTRL)
    CONTROL = 'tirante';  if isempty(X_CTRL), X_CTRL = L; end
    caso = sprintf('COLECTOR CIRCULAR con tirante %.3f m conocido en x = %.1f m', Y_CTRL, X_CTRL);
    porque = 'cargaste D e Y_CTRL';
  else
    CONTROL = 'caida';
    caso = 'COLECTOR CIRCULAR con caida libre al final (x = L)';
    porque = 'cargaste D y L, sin H_LAGO_B';
  end
  motor = 'motor_circular.m';

elseif isempty(Q) && hayA
  % ------------------ COMPUERTA con Q INCOGNITA (lago A) -----------------
  if isempty(H_LAGO_A), error('Compuerta con Q = []: carga H_LAGO_A (lago a L_ARRIBA m aguas arriba).'); end
  if ischar(A_COMPUERTA), error('Compuerta con Q = []: A_COMPUERTA tiene que ser un numero.'); end
  a = A_COMPUERTA;  h_lago = 0;
  if ~isempty(H_LAGO_B), CONTROL = 'lago'; h_lago = H_LAGO_B; ctrl = sprintf('LAGO %.3f m a L = %.1f m', H_LAGO_B, L);
  elseif ~isempty(L),    CONTROL = 'caida'; ctrl = sprintf('CAIDA LIBRE a L = %.1f m', L);
  else                   CONTROL = 'yn';    ctrl = 'canal MUY LARGO aguas abajo'; end
  caso = sprintf('CANAL %s con COMPUERTA a = %.3f m y Q INCOGNITA (lago A a %.0f m), %s', upper(secc), a, L_ARRIBA, ctrl);
  porque = 'Q = [] con A_COMPUERTA y H_LAGO_A cargados';
  motor = 'motor_compuerta.m';

elseif isempty(Q)
  % ---------------------------- DOS LAGOS --------------------------------
  if isempty(H_LAGO_A), error('Q = [] (incognita): carga H_LAGO_A (y H_LAGO_B, o [] si descarga libre).'); end
  if isempty(L),        error('Dos lagos: carga L (largo del canal, m).'); end
  hLA = H_LAGO_A;  hLB = H_LAGO_B;
  if isempty(hLB)
    caso = sprintf('CANAL %s ENTRE DOS LAGOS, Q incognita, descarga LIBRE al final', upper(secc));
    porque = 'Q = [] y H_LAGO_B = []';
  else
    caso = sprintf('CANAL %s ENTRE DOS LAGOS, Q incognita', upper(secc));
    porque = 'Q = [] y cargaste H_LAGO_A y H_LAGO_B';
  end
  motor = 'motor_dos_lagos.m';

else
  % --------------------- CANAL CON Q DATO (con o sin compuerta) ----------
  if ~isempty(H_LAGO_A)
    printf('AVISO: H_LAGO_A se ignora porque Q es dato (solo sirve para dos lagos).\n');
  end
  h_lago = 0;
  if ~isempty(H_LAGO_B)
    if isempty(L), error('Con H_LAGO_B hace falta L (distancia al lago, m).'); end
    CONTROL = 'lago';  h_lago = H_LAGO_B;
    ctrl = sprintf('LAGO de tirante %.3f m a L = %.1f m', H_LAGO_B, L);
    pq   = 'H_LAGO_B y L cargados';
  elseif ~isempty(L)
    CONTROL = 'caida';
    ctrl = sprintf('CAIDA LIBRE a L = %.1f m', L);
    pq   = 'L cargado sin H_LAGO_B';
  else
    CONTROL = 'yn';
    ctrl = 'canal MUY LARGO (aguas abajo se recupera yn)';
    pq   = 'L = []';
  end
  if hayA
    a = A_COMPUERTA;
    if ischar(a) && strcmpi(a,'y')
      if isempty(Y_ARRIBA), error('A_COMPUERTA = ''y'' necesita Y_ARRIBA = [distancia tirante].'); end
      a = [];
      caso = sprintf('CANAL %s con COMPUERTA: abertura para y = %.3f m a %.1f m aguas arriba, %s', ...
                     upper(secc), Y_ARRIBA(2), Y_ARRIBA(1), ctrl);
    elseif ischar(a)
      if isempty(TAU_MAX), error('A_COMPUERTA = ''min'' necesita TAU_MAX.'); end
      a = [];
      caso = sprintf('CANAL %s con COMPUERTA de abertura MINIMA por TAU_MAX, %s', upper(secc), ctrl);
    else
      caso = sprintf('CANAL %s con COMPUERTA a = %.3f m, %s', upper(secc), a, ctrl);
    end
    porque = ['A_COMPUERTA cargada, ' pq];
    motor = 'motor_compuerta.m';
  else
    caso = sprintf('CANAL %s SIN COMPUERTA, %s', upper(secc), ctrl);
    porque = ['Q dato sin A_COMPUERTA, ' pq];
    motor = 'motor_canal.m';
  end
  if m == 0, porque = [porque ', m = 0']; end
end

printf('\nCASO DETECTADO: %s\n   (porque %s)\n', caso, porque);
source(fullfile(MOTORES, motor));

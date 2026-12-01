% =========================================================================
%  Bombas.m   -   BOMBEO: PUNTO DE FUNCIONAMIENTO, POTENCIA Y CAVITACION
%  (1 bomba, N en SERIE o N en PARALELO; bombas iguales o distintas)
% =========================================================================
%
%  CUANDO USAR
%    Bomba(s) que llevan agua de un punto 1 (succion) a un punto 2
%    (impulsion) por una tuberia de succion (Ls, Ds) y una de impulsion
%    (Li, Di), con perdidas Darcy-Colebrook + localizadas k.
%    Bombas iguales: cargar solo B{1}.  Distintas: cargar B{1}, B{2}, ...
%
%  COMO DETECTA EL CASO (cargas lo que da la letra, lo que falta va en [])
%    NB = 1 ...................... una bomba sola
%    NB > 1 y CONFIG = [] ........ elige SOLO entre serie y paralelo:
%        ninguna bomba llega al desnivel (H a Q=0 <= Hest) -> SERIE
%          (se SUMAN LAS H a igual Q; en paralelo la H maxima no sube)
%        alguna llega ............ -> PARALELO (se SUMAN LOS Q a igual H,
%          succion e impulsion COMUNES). Antes de los resultados imprime
%          el punto de funcionamiento de las dos, para comparar.
%    NB > 1 y CONFIG = 'serie' / 'paralelo' ... se respeta lo que pongas
%    p1 = [] ..................... punto 1 = superficie libre de un tanque o
%                                  rio abierto (v1 = 0, p1 = 0)
%    p1 cargado .................. punto 1 = MANOMETRO en la caneria de
%                                  succion (v1 = vs, p1 = lectura)
%    D_TOBERA = [] ............... llega a un TANQUE: + K_SAL*vi^2/2g
%    D_TOBERA cargado ............ sale en CHORRO a la atmosfera por la tobera:
%                                  + vt^2/2g  (sin tobera: D_TOBERA = Di)
%
%  QUE TE DA (lo que suelen pedir)
%    - si la configuracion LEVANTA el desnivel (cuantas bombas, serie o paralelo)
%    - punto de funcionamiento Q, H del sistema y de CADA bomba
%    - rendimiento y potencia consumida por bomba y total  P = rho g Q H / eta
%    - NPSH disponible vs requerido de cada bomba -> cavita / no cavita
%    - perdidas por tramo y coeficientes K de la instalacion (dH = K Q^2)
%    - Q_OBJETIVO: el kv (o la z2, o la z1) que hace falta para ese caudal
%    - MANOMETROS = [pA pB]: H medida directa -> Q de cada bomba
%    - grafico: H-Q (bombas + instalacion), eta-Q y NPSH-Q
%
%  NO USAR / NO CUBRE
%    - bifurcaciones (una bomba que alimenta dos depositos): sistema aparte
%    - paralelo donde cada bomba tiene su propia succion/impulsion antes de unirse
%    - cambio de velocidad de giro: leyes de semejanza en CALCULOS SUELTOS
%
%  COMO CORRER
%    Octave: abrir este archivo y F5 (o escribir  Bombas  en la consola
%    parado en esta carpeta). Editar SOLO el bloque EDITAR ACA.
%
%  Formulas
%    Hm(Q) = (z2 + p2/gam) - (z1 + p1/gam + v1^2/2g) + dS + dI + h_salida
%    dS = (f_s Ls/Ds + ks) vs^2/2g          dI = (f_i Li/Di + ki + kv) vi^2/2g
%    HA = z1 + p1/gam + v1^2/2g - dS        (carga a la entrada de la bomba)
%    NPSHd = (patm - pv)/gam + HA - zB      ((patm - pv)/gam = 10.1 m a ~20 C)
%    OJO 1: con tanque (p1 = []) es v1 = 0. Los scripts viejos (Bomba_sola.m,
%      Bombas_*.m) sumaban SIEMPRE vs^2/2g en HA: eso vale solo si el punto 1
%      es un manometro en la caneria (2022 dic). Con tanque inflaba NPSHd.
%    OJO 2: K_SAL = 0 si el enunciado dice que ks, ki "incluyen todas las
%      perdidas" (2019 jul). Si no, la salida al tanque es K_SAL = 1.
%    Serie: NPSHd de la bomba k = NPSHd de la 1ra + H de las anteriores.
%    Paralelo: NPSHd con el Q TOTAL (succion comun); NPSHr con el Q de c/bomba.
%
%  Datos de ejemplo: 2019 febrero, Ej. 4 (2 bombas iguales en serie).
% =========================================================================
1;
clear; clc; close all;

%% ============================ EDITAR ACA ================================
NB     = 2;             % cantidad de bombas
CONFIG = [];            % [] = lo decide el script | 'serie' | 'paralelo' (si la letra lo impone)

% --- curva(s) de catalogo: Q en m3/s, H en m, eta en %, NPSHr en m ---
B = {};
B{1}.Q     = [0 2.5 5 7.5 10 12.5 15]/1000;   % (dato en L/s -> /1000)
B{1}.H     = [39 38 35 31 26 20 13];
B{1}.eta   = [0 45 66 70 67 57 40];
B{1}.NPSHr = [4.0 4.5 5.3 6.5 8.0 10.0 13.0];
% B{2}.Q = [...]/1000;  B{2}.H = [...];  B{2}.eta = [...];  B{2}.NPSHr = [...];
%   ^ SOLO si la bomba 2 es distinta (si no se carga, se copia la B{1})

% --- punto 1 y succion ---
z1    = -1;             % cota de la superficie libre o del manometro (m)
p1    = [];             % [] = tanque/rio abierto | lectura del MANOMETRO de succion (kPa rel.)
Ls    = 2;              % largo de succion (m)
Ds    = 0.100;          % diametro de succion (m)
ks    = 1;              % suma de k localizadas en la succion
eps_s = 0.05e-3;        % rugosidad absoluta succion (m)

% --- bomba(s) ---
zB    = 0;              % cota del eje de la(s) bomba(s) (m) -> NPSH

% --- punto 2 e impulsion ---
z2    = 50;            % cota de la superficie libre / de la tobera (m)
p2    = 0;              % presion RELATIVA en el punto 2 (kPa)
Li    = 60;             % largo de impulsion (m)
Di    = 0.075;          % diametro de impulsion (m)
ki    = 3;              % suma de k localizadas en la impulsion
kv    = 0;              % valvula (se suma a ki)
eps_i = 0.05e-3;        % rugosidad absoluta impulsion (m)
K_SAL = 1;              % llega a tanque: perdida de salida (0 si ki ya "incluye todas")
D_TOBERA = [];          % [] = llega a un tanque | diametro de la tobera (m) -> chorro

% --- preguntas extra (dejar [] si no las piden) ---
Q_OBJETIVO = [];        % m3/s: caudal que se quiere lograr ...
INCOGNITA  = 'kv';      % ... ajustando: 'kv' (valvula) | 'z2' (cota max) | 'z1'
MANOMETROS = [];        % [pA pB] en kPa relativas, a la entrada/salida de la(s)
                        % bomba(s), misma cota y diametro -> H = (pB-pA)/gam
D_MAN      = [];        % diametro donde estan los manometros (m) -> v para NPSHd

% --- fluido ---
g       = 9.81;         % gravedad (algunas soluciones oficiales usan 9.8)
rho     = 1000;         % densidad (kg/m3)
nu      = 1e-6;         % viscosidad cinematica (m2/s)
HATM_PV = 10.1;         % (patm - pv)/gamma en m de columna de agua (~20 C)
GUARDAR_PNG = '';       % ej. 'bombas.png'; '' = no guardar
%% ========================================================================


%% =============================== CALCULO ================================
% ---- funciones (definidas antes de usarse) ----
function f = f_colebrook(Re, rel)
  % factor de friccion de Darcy (Colebrook-White; laminar 64/Re)
  if Re <= 0, f = 0; return; end
  if Re < 2000, f = 64/Re; return; end
  x = -1.8*log10(6.9/Re + (rel/3.7)^1.11);        % arranque Haaland (1/sqrt f)
  for it = 1:60
    xn = -2*log10(rel/3.7 + 2.51*x/Re);
    if abs(xn - x) < 1e-13, x = xn; break; end
    x = xn;
  end
  f = 1/x^2;
end

function y = tabla(x, yv, q)
  % pchip dentro de la tabla, lineal afuera (sin disparates de extrapolacion)
  y = interp1(x, yv, q, 'pchip');
  n = numel(x);
  hi = q > x(end);  lo = q < x(1);
  y(hi) = yv(n) + (yv(n) - yv(n-1))/(x(n) - x(n-1))*(q(hi) - x(n));
  y(lo) = yv(1) + (yv(2) - yv(1))/(x(2) - x(1))*(q(lo) - x(1));
end

function h = Hb(b, q),     h = tabla(b.Q, b.H, q);     end
function e = etab(b, q),   e = tabla(b.Q, b.eta, q);   end
function r = NPSHrb(b, q), r = tabla(b.Q, b.NPSHr, q); end

function q = Qb_de_H(b, h)
  % caudal que da UNA bomba contra una carga h (0 si no llega: retencion)
  qtop = 1.5*max(b.Q);
  [hpk, ipk] = max(b.H);  qpk = b.Q(ipk);
  if h >= hpk, q = 0; return; end
  if h <= Hb(b, qtop), q = qtop; return; end
  q = fzero(@(x) Hb(b, x) - h, [qpk qtop]);
end

function H = Heq_de_Q(Q, B, CONFIG)
  % curva del CONJUNTO de bombas: H que entrega para un caudal total Q
  switch CONFIG
    case 'sola'
      H = Hb(B{1}, Q);
    case 'serie'                                   % suma de H a igual Q
      H = 0;
      for k = 1:numel(B), H = H + Hb(B{k}, Q); end
    case 'paralelo'                                % suma de Q a igual H
      hhi = max(cellfun(@(b) max(b.H), B));
      hlo = min(cellfun(@(b) Hb(b, 1.5*max(b.Q)), B));
      S = @(h) sum(cellfun(@(b) Qb_de_H(b, h), B)) - Q;
      if S(hlo) < 0, H = hlo; else, H = fzero(S, [hlo hhi]); end
  end
end

function I = instalacion(Q, P)
  % curva de la instalacion y perdidas para un caudal total Q
  gam = P.rho*P.g;
  I.vs = Q/(pi*P.Ds^2/4);  I.vi = Q/(pi*P.Di^2/4);
  I.fs = f_colebrook(I.vs*P.Ds/P.nu, P.eps_s/P.Ds);
  I.fi = f_colebrook(I.vi*P.Di/P.nu, P.eps_i/P.Di);
  I.dS = (I.fs*P.Ls/P.Ds + P.ks)*I.vs^2/(2*P.g);
  I.dI = (I.fi*P.Li/P.Di + P.ki + P.kv)*I.vi^2/(2*P.g);
  if strcmp(P.ORIGEN, 'manometro'), I.h1v = I.vs^2/(2*P.g); else, I.h1v = 0; end
  if strcmp(P.DESCARGA, 'chorro')
    Dt = P.D_TOBERA;  if isempty(Dt), Dt = P.Di; end
    I.vt = Q/(pi*Dt^2/4);  I.hsal = I.vt^2/(2*P.g);
  else
    I.vt = I.vi;  I.hsal = P.K_SAL*I.vi^2/(2*P.g);
  end
  I.Hest = (P.z2 + P.p2*1000/gam) - (P.z1 + P.p1*1000/gam);   % desnivel estatico
  I.HA   = P.z1 + P.p1*1000/gam + I.h1v - I.dS;
  I.Hm   = I.Hest - I.h1v + I.dS + I.dI + I.hsal;
end

function h = Hm_de_Q(Q, P)
  I = instalacion(Q, P);  h = I.Hm;
end

function qc = Qcap(B, CONFIG)
  % caudal total maximo de catalogo del conjunto
  qm = cellfun(@(b) max(b.Q), B);
  switch CONFIG
    case 'sola',     qc = qm(1);
    case 'serie',    qc = min(qm);
    case 'paralelo', qc = sum(qm);
  end
end

function R = resolver(P, B, CONFIG)
  % punto de funcionamiento + valores por bomba
  gam = P.rho*P.g;  nb = numel(B);
  R.ok = true;  R.aviso = '';
  qb = 1.5*Qcap(B, CONFIG);
  if isempty(P.MANOMETROS)
    G = @(Q) Heq_de_Q(Q, B, CONFIG) - Hm_de_Q(Q, P);
    if G(1e-7) <= 0
      R.ok = false;
      R.aviso = 'NO LEVANTA: la H a Q=0 del conjunto no supera la de la instalacion';
      return;
    end
    if G(qb) > 0
      R.ok = false;
      R.aviso = 'el cruce queda a Q > 1.5 Qmax de catalogo: revisar datos';
      return;
    end
    R.Q = fzero(G, [1e-7 qb]);
    R.H = Heq_de_Q(R.Q, B, CONFIG);
  else
    R.H = (P.MANOMETROS(2) - P.MANOMETROS(1))*1000/gam;
    if strcmp(CONFIG, 'paralelo')
      R.Q = sum(cellfun(@(b) Qb_de_H(b, R.H), B));
    else
      F = @(q) Heq_de_Q(q, B, CONFIG) - R.H;
      if F(0) <= 0, R.ok = false; R.aviso = 'la H medida supera la H a Q=0'; return; end
      R.Q = fzero(F, [0 qb]);
    end
  end
  R.I = instalacion(R.Q, P);
  % --- por bomba ---
  R.Qk = zeros(1, nb);  R.Hk = R.Qk;
  for k = 1:nb
    if strcmp(CONFIG, 'paralelo')
      R.Qk(k) = Qb_de_H(B{k}, R.H);  R.Hk(k) = R.H;
    else
      R.Qk(k) = R.Q;  R.Hk(k) = Hb(B{k}, R.Q);
    end
    R.etak(k)  = etab(B{k}, R.Qk(k));
    R.Pk(k)    = gam*R.Qk(k)*R.Hk(k)/(R.etak(k)/100);
    R.NPSHr(k) = NPSHrb(B{k}, R.Qk(k));
    if R.Qk(k) > max(B{k}.Q) || (R.Qk(k) > 0 && R.Qk(k) < min(B{k}.Q))
      R.aviso = [R.aviso sprintf('bomba %d fuera de la tabla (extrapolado). ', k)];
    end
  end
  % --- NPSH disponible ---
  if isempty(P.MANOMETROS)
    base = P.HATM_PV + R.I.HA - P.zB;
  else
    vA = R.Q/(pi*P.D_MAN^2/4);
    base = P.HATM_PV + P.MANOMETROS(1)*1000/gam + vA^2/(2*P.g);
  end
  if strcmp(CONFIG, 'serie')
    R.NPSHd = base + [0 cumsum(R.Hk(1:end-1))];   % cada bomba recibe lo que gano la anterior
  else
    R.NPSHd = base*ones(1, nb);
  end
end

function m = margen_cavitacion(P, B, CONFIG)
  % NPSHd - NPSHr de la bomba mas comprometida (para buscar cotas limite)
  R = resolver(P, B, CONFIG);
  m = min(R.NPSHd - R.NPSHr);
end

function s = ifelse_str(c, a, b)
  if c, s = a; else, s = b; end
end

function B = armar_B(B, NB)
  % bombas iguales -> copia de B{1}; sobrantes afuera
  for k = numel(B)+1:NB, B{k} = B{1}; end
  if numel(B) > NB, B = B(1:NB); end
end

function txt = txt_pf(P, B, CONFIG)
  % resumen de una linea del punto de funcionamiento (para comparar)
  try
    R = resolver(P, B, CONFIG);
    if ~R.ok, txt = R.aviso; return; end
    txt = sprintf('Q = %.3f L/s   H = %.2f m   P = %.2f kW', R.Q*1000, R.H, sum(R.Pk)/1000);
  catch
    txt = 'no se pudo resolver';
  end
end


%% ============================ DETECTOR ==================================
if isempty(p1)
  ORIGEN = 'tanque';     p1 = 0;
  c1 = 'succion desde TANQUE abierto (v1 = 0)';          q1 = 'p1 = []';
else
  ORIGEN = 'manometro';
  c1 = sprintf('MANOMETRO en la succion (p1 = %g kPa, v1 = vs)', p1);  q1 = 'p1 cargado';
end
if isempty(D_TOBERA)
  DESCARGA = 'tanque';   c2 = 'descarga a TANQUE';       q2 = 'D_TOBERA = []';
else
  DESCARGA = 'chorro';
  c2 = sprintf('CHORRO por tobera D = %.3f m', D_TOBERA);  q2 = 'D_TOBERA cargado';
end

P = struct('g',g, 'rho',rho, 'nu',nu, 'HATM_PV',HATM_PV, ...
           'ORIGEN',ORIGEN, 'z1',z1, 'p1',p1, 'Ls',Ls, 'Ds',Ds, 'ks',ks, 'eps_s',eps_s, ...
           'zB',zB, 'DESCARGA',DESCARGA, 'z2',z2, 'p2',p2, 'Li',Li, 'Di',Di, ...
           'ki',ki, 'kv',kv, 'eps_i',eps_i, 'K_SAL',K_SAL, 'D_TOBERA',D_TOBERA, ...
           'D_MAN',D_MAN);
P.MANOMETROS = MANOMETROS;                       % (aparte: struct() con [] da struct vacio)

comparar = false;
if NB <= 1 && isempty(CONFIG)
  CONFIG = 'sola';   q0 = 'NB = 1';
elseif ~isempty(CONFIG)
  q0 = sprintf('CONFIG = ''%s'' cargado', CONFIG);
else
  Bn    = armar_B(B, NB);
  Hest0 = instalacion(0, P).Hest;
  H0max = max(cellfun(@(b) max(b.H), Bn));
  if H0max <= Hest0
    CONFIG = 'serie';
    q0 = sprintf('ninguna bomba llega sola: H(Q=0) = %.2f <= Hest = %.2f m', H0max, Hest0);
  else
    CONFIG = 'paralelo';
    q0 = sprintf('una bomba ya levanta: H(Q=0) = %.2f > Hest = %.2f m -> falta caudal', H0max, Hest0);
  end
  comparar = true;
end
txc = struct('sola','1 BOMBA', 'serie',sprintf('%d BOMBAS EN SERIE', NB), ...
             'paralelo',sprintf('%d BOMBAS EN PARALELO', NB));
printf('\nCASO DETECTADO: %s, %s, %s\n   (porque %s; %s; %s)\n', ...
       txc.(CONFIG), c1, c2, q0, q1, q2);
if comparar
  printf('   comparacion  serie   : %s\n', txt_pf(P, Bn, 'serie'));
  printf('                paralelo: %s\n', txt_pf(P, Bn, 'paralelo'));
end

% ---- armado de datos ----
if strcmp(CONFIG, 'sola'), NB = 1; B = B(1); end
B_cargadas = numel(B);
B = armar_B(B, NB);
iguales = (B_cargadas == 1);

R = resolver(P, B, CONFIG);

% ---- Q objetivo: kv / z2 / z1 que hace falta ----
hay_obj = ~isempty(Q_OBJETIVO) && isempty(MANOMETROS);
if hay_obj
  I0   = instalacion(Q_OBJETIVO, P);
  Hreq = Heq_de_Q(Q_OBJETIVO, B, CONFIG);
  res  = Hreq - I0.Hm;                           % carga que sobra en Q_OBJETIVO
  P2 = P;
  switch INCOGNITA
    case 'kv', P2.kv = P.kv + res/(I0.vi^2/(2*g));  val_obj = P2.kv;
    case 'z2', P2.z2 = P.z2 + res;                   val_obj = P2.z2;
    case 'z1', P2.z1 = P.z1 - res;                   val_obj = P2.z1;
  end
  R2 = resolver(P2, B, CONFIG);
end


%% ========================== RESULTADOS A ENTREGAR ========================
nb = numel(B);
txtc = struct('sola','1 bomba', 'serie',sprintf('%d bombas en SERIE', nb), ...
              'paralelo',sprintf('%d bombas en PARALELO', nb));
printf('\n==================== RESULTADOS A ENTREGAR ====================\n');
if nb > 1, txtc.(CONFIG) = [txtc.(CONFIG) ifelse_str(iguales, ' iguales', ' distintas')]; end
printf(' Configuracion: %s   g = %.2f   rho = %g\n', txtc.(CONFIG), g, rho);

function imprimir_pf(R, B, CONFIG, P, conman)
  printf('---------------------------------------------------------------\n');
  if ~R.ok, printf(' *** %s ***\n', R.aviso); return; end
  printf(' PUNTO DE FUNCIONAMIENTO (sistema)\n');
  printf('   Q = %.3f L/s  (%.5f m3/s)      H = %.2f m\n', R.Q*1000, R.Q, R.H);
  I = R.I;
  if ~conman
    printf('   succion  : vs = %.3f m/s  f = %.4f  perdida dS = %.3f m\n', I.vs, I.fs, I.dS);
    printf('   impulsion: vi = %.3f m/s  f = %.4f  perdida dI = %.3f m\n', I.vi, I.fi, I.dI);
    if strcmp(P.DESCARGA, 'chorro')
      printf('   chorro   : vt = %.3f m/s  vt^2/2g = %.3f m\n', I.vt, I.hsal);
    elseif I.hsal > 0
      printf('   salida al tanque: K_SAL vi^2/2g = %.3f m\n', I.hsal);
    end
    if I.h1v > 0, printf('   (punto 1 manometro: resta vs^2/2g = %.3f m)\n', I.h1v); end
    printf('   HA (entrada bomba) = %.3f m    Hm = Hest + perdidas = %.2f + %.2f\n', ...
           I.HA, I.Hest, I.Hm - I.Hest);
    printf('   K succion = %.1f   K impulsion (+salida) = %.1f   (dH = K Q^2, Q en m3/s)\n', ...
           I.dS/R.Q^2, (I.dI + I.hsal)/R.Q^2);
  else
    printf('   (H de los manometros: H = (pB - pA)/gamma)\n');
  end
  printf(' POR BOMBA\n');
  printf('   Bomba |  Q (L/s) |   H (m) | eta (%%) |  P (kW) | NPSHr (m) | NPSHd (m) | cavita?\n');
  for k = 1:numel(B)
    printf('     %d   | %8.3f | %7.2f | %7.1f | %7.2f | %9.2f | %9.2f | %s\n', k, ...
           R.Qk(k)*1000, R.Hk(k), R.etak(k), R.Pk(k)/1000, R.NPSHr(k), R.NPSHd(k), ...
           ifelse_str(R.NPSHd(k) < R.NPSHr(k), 'SI CAVITA', ...
                      sprintf('no (margen %.2f m)', R.NPSHd(k) - R.NPSHr(k))));
  end
  printf('   POTENCIA TOTAL CONSUMIDA = %.2f kW\n', sum(R.Pk)/1000);
  if ~isempty(R.aviso), printf('   AVISO: %s\n', R.aviso); end
end

% --- levanta? ---
if isempty(MANOMETROS)
  Hest = instalacion(0, P).Hest;
  H0_1 = max(B{1}.H);
  qmin = max(cellfun(@(b) min(b.Q), B));       % primer Q de la tabla (sin extrapolar)
  H0_c = Heq_de_Q(max(qmin, 1e-7), B, CONFIG);
  printf(' Desnivel estatico a vencer = %.2f m\n', Hest);
  printf(' H maxima (Q de tabla mas chico): 1 bomba = %.2f m  |  %s = %.2f m  -> %s\n', ...
         H0_1, CONFIG, H0_c, ifelse_str(H0_c > Hest, 'LEVANTA', 'NO LEVANTA'));
  if H0_1 <= Hest
    printf('   1 bomba sola no llega, y en paralelo la H maxima no sube: va en SERIE,\n');
    printf('   minimo %d bombas iguales a la B{1}.\n', ceil(Hest/H0_1 + 1e-9));
  end
end

imprimir_pf(R, B, CONFIG, P, ~isempty(MANOMETROS));

if hay_obj
  printf('---------------------------------------------------------------\n');
  printf(' Q OBJETIVO = %.3f L/s  -> H del conjunto en ese Q = %.2f m\n', Q_OBJETIVO*1000, Hreq);
  switch INCOGNITA
    case 'kv'
      printf(' kv NECESARIO = %.2f   (kv = [H_bomba - Hm(kv=%g)]/(vi^2/2g))\n', val_obj, kv);
      if val_obj < 0
        printf('   kv < 0: con la valvula abierta el caudal YA es menor -> no se logra cerrando\n');
      end
    case 'z2'
      printf(' z2 MAXIMA = %.2f m   (para que el caudal no baje de Q_OBJETIVO)\n', val_obj);
    case 'z1'
      printf(' z1 MINIMA = %.2f m   (para que el caudal no baje de Q_OBJETIVO)\n', val_obj);
  end
  printf(' Nuevo punto de funcionamiento con %s = %.2f:\n', INCOGNITA, val_obj);
  imprimir_pf(R2, B, CONFIG, P2, false);
end
printf('===============================================================\n\n');


%% =============================== GRAFICO ================================
azul = [0 0.30 0.75]; rojo = [0.85 0 0]; verde = [0 0.55 0]; gris = [0.4 0.4 0.4];
figure('name', 'Bombas - punto de funcionamiento');
qc = Qcap(B, CONFIG);
if R.ok, qmax_g = max(1.15*qc, 1.2*R.Q); else, qmax_g = 1.15*qc; end
Qg = linspace(0, qmax_g, 200);

% --- H-Q ---
ax1 = subplot(2, 1, 1); hold on; grid on;
set(ax1, 'position', [0.08 0.58 0.60 0.36]);     % deja lugar a la derecha para la leyenda
hl = []; tl = {};
nbg = ifelse_str(iguales, 1, nb);
for k = 1:nbg
  qk = linspace(min(B{k}.Q), max(B{k}.Q), 100);
  h_ = plot(qk*1000, Hb(B{k}, qk), '--', 'color', gris, 'linewidth', 1);
  plot(B{k}.Q*1000, B{k}.H, 'o', 'color', gris, 'markersize', 4);
  if k == 1, hl(end+1) = h_; tl{end+1} = ifelse_str(nb > 1, 'bomba individual', 'bomba'); end
end
if nb > 1
  if strcmp(CONFIG, 'paralelo')
    hhi = max(cellfun(@(b) max(b.H), B));
    hlo = max(cellfun(@(b) min(b.H), B));
    hh = linspace(hlo, hhi, 120);
    qq = arrayfun(@(h) sum(cellfun(@(b) Qb_de_H(b, h), B)), hh);
  else
    qq = linspace(0, qc, 120);
    qq(1) = max(qq(1), min(B{1}.Q));
    hh = arrayfun(@(q) Heq_de_Q(q, B, CONFIG), qq);
  end
  hl(end+1) = plot(qq*1000, hh, '-', 'color', azul, 'linewidth', 2);
  tl{end+1} = sprintf('conjunto (%s)', CONFIG);
end
if isempty(MANOMETROS)
  hm = arrayfun(@(q) Hm_de_Q(q, P), Qg);
  hl(end+1) = plot(Qg*1000, hm, '-', 'color', rojo, 'linewidth', 2);
  tl{end+1} = 'instalacion';
  if hay_obj && R2.ok
    hm2 = arrayfun(@(q) Hm_de_Q(q, P2), Qg);
    hl(end+1) = plot(Qg*1000, hm2, '--', 'color', rojo, 'linewidth', 1.5);
    tl{end+1} = sprintf('instalacion con %s = %.2f', INCOGNITA, val_obj);
    plot(R2.Q*1000, R2.H, 'kd', 'markerfacecolor', 'w', 'markersize', 7);
  end
elseif R.ok
  hl(end+1) = plot([0 qmax_g*1000], [R.H R.H], '-', 'color', rojo, 'linewidth', 1.5);
  tl{end+1} = 'H de manometros';
end
if R.ok
  hl(end+1) = plot(R.Q*1000, R.H, 'ks', 'markerfacecolor', 'k', 'markersize', 8);
  tl{end+1} = sprintf('PF: Q = %.2f L/s, H = %.2f m', R.Q*1000, R.H);
  if nb > 1
    plot(R.Qk*1000, R.Hk, 'o', 'color', azul, 'markerfacecolor', azul, 'markersize', 6);
  end
end
htop = max(cellfun(@(b) max(b.H), B));
if strcmp(CONFIG, 'serie'), htop = sum(cellfun(@(b) max(b.H), B)); end
if R.ok, htop = max(htop, R.H); end
if hay_obj && R2.ok, htop = max(htop, R2.H); end
xlim([0 qmax_g*1000]); ylim([0 1.35*htop]);   % tope: la instalacion no aplasta la bomba
xlabel('Q (L/s)'); ylabel('H (m)');
title(sprintf('Curvas H-Q: %s', txtc.(CONFIG)));
% leyenda armada a mano en un eje vacio a la derecha (no tapa curvas y se ve
% igual en cualquier toolkit grafico)
axl = axes('position', [0.70 0.58 0.29 0.36]); hold on; axis off;
n = numel(hl);  xlim([0 1]);  ylim([0.5 n + 0.5]);
for k = 1:n
  yk = n + 1 - k;
  plot([0.02 0.20], [yk yk], 'color', get(hl(k), 'color'), 'linestyle', get(hl(k), 'linestyle'), ...
       'linewidth', get(hl(k), 'linewidth'));
  plot(0.11, yk, 'linestyle', 'none', 'color', get(hl(k), 'color'), 'marker', get(hl(k), 'marker'), ...
       'markerfacecolor', get(hl(k), 'markerfacecolor'), 'markersize', get(hl(k), 'markersize'));
  text(0.25, yk, tl{k}, 'fontsize', 8, 'verticalalignment', 'middle');
end

% --- eta-Q ---
subplot(2, 2, 3); hold on; grid on;
for k = 1:nbg
  qk = linspace(min(B{k}.Q), max(B{k}.Q), 100);
  plot(qk*1000, etab(B{k}, qk), '-', 'color', ifelse_str(k == 1, azul, verde), 'linewidth', 1.5);
end
if R.ok
  plot(R.Qk*1000, R.etak, 'ks', 'markerfacecolor', 'k');
  for k = 1:nb
    text(R.Qk(k)*1000, R.etak(k), sprintf('  %.1f %%', R.etak(k)), 'fontsize', 8);
  end
end
xlabel('Q por bomba (L/s)'); ylabel('\eta (%)'); title('Rendimiento');

% --- NPSH-Q ---
subplot(2, 2, 4); hold on; grid on;
for k = 1:nbg
  qk = linspace(min(B{k}.Q), max(B{k}.Q), 100);
  plot(qk*1000, NPSHrb(B{k}, qk), '-', 'color', rojo, 'linewidth', 1.5);
end
if isempty(MANOMETROS) && ~strcmp(CONFIG, 'paralelo')
  qn = linspace(min(B{1}.Q), max(B{1}.Q), 100);
  qn(qn <= 0) = 1e-7;
  nd = arrayfun(@(q) HATM_PV + instalacion(q, P).HA - zB, qn);
  plot(qn*1000, nd, '-', 'color', verde, 'linewidth', 1.5);
end
if R.ok
  plot(R.Qk*1000, R.NPSHr, 'o', 'color', rojo, 'markerfacecolor', rojo);
  plot(R.Qk*1000, R.NPSHd, 's', 'color', verde, 'markerfacecolor', verde);
end
xlabel('Q por bomba (L/s)'); ylabel('NPSH (m)');
title('NPSH: requerido (rojo) vs disponible (verde)');
yl = ylim; ylim([0 yl(2)]);

if ~isempty(GUARDAR_PNG), print(GUARDAR_PNG, '-dpng', '-r150'); end


%% =========================== CALCULOS SUELTOS ===========================
% Las funciones y los datos quedan cargados: descomentar y correr la linea.
%
% I = instalacion(0.010, P)          % perdidas, HA y Hm para otro caudal Q (m3/s)
% Heq_de_Q(0.010, B, CONFIG)         % H que da el conjunto de bombas para ese Q
% Qb_de_H(B{1}, 30)                  % Q que da UNA bomba contra 30 m
% f_colebrook(1.5e5, 0.0002)         % f de Darcy para Re y eps/D
%
% --- z1 MINIMA sin cavitar (rio que baja) ---
% fzero(@(z) margen_cavitacion(setfield(P,'z1',z), B, CONFIG), [z1-10 z1])
% --- zB MAXIMA (cota maxima de la bomba) sin cavitar ---
% fzero(@(z) margen_cavitacion(setfield(P,'zB',z), B, CONFIG), [zB zB+10])
%
% --- leyes de semejanza (otra velocidad de giro n2, mismo rodete) ---
% r = n2/n1;   % eta igual; NPSHr ~ r^2 (aprox.)
% for k = 1:numel(B), B{k}.Q = B{k}.Q*r; B{k}.H = B{k}.H*r^2; end   % TODAS las bombas
% R = resolver(P, B, CONFIG)
%
% --- potencia de un punto cualquiera (kW) ---
% rho*g*Q*H/(eta/100)/1000

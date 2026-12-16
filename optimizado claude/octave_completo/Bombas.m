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
%  EXTRA DE ESTA COPIA (octave_completo) - preguntas de examen que el
%  original resolvia a mano
%    p1_tanque ........ presion sobre el tanque de SUCCION (kPa rel.), si p1 = []
%    INCOGNITA ........ ademas de 'kv','z2','z1': 'p2' (presion del tanque de
%                       llegada, 2026 feb) y 'p1' (del tanque de succion)
%    MAN_IMP = [p z] .. UN manometro en la impulsion, a la salida de la(s)
%                       bomba(s) (diametro Di): fija Q, y con INCOGNITA da la
%                       cota/kv/presion que cierra la instalacion (2020 dic, 2022 jul)
%    LIMITE_CAV ....... 'z1' | 'zB' | 'p1' | 'p2' | 'p_tanque' | 'Ls' : valor
%                       limite que hace NPSHd = NPSHr (z1 min, cota max de la
%                       bomba, presion minima, largo max de succion). El Q se
%                       recalcula; LIM_Q_FIJO = true lo deja fijo. 'p_tanque' =
%                       succion y llegada al MISMO tanque (recirculacion, 2020 feb).
%                       Con 'Ls' y L_TOTAL cargado: Li = L_TOTAL - Ls (2024 mar)
%    N_RAMAS > 1 ...... al final de la impulsion se abre en N ramas IGUALES
%                       (Lr, Dr, kr), Q/N por rama; cada una descarga por
%                       D_TOBERA o a tanque (2023 jul)
%    SUCC_INDIV ....... paralelo con SUCCION PROPIA de cada bomba (Ls,Ds,ks
%                       iguales para todas) antes del nudo comun (2023 dic)
%    V_MAX ............ velocidad maxima en la caneria de salida (Di, o Dr si hay
%                       ramas): fija Q_OBJETIVO = V_MAX * A  (2024 dic)
%    KV_TABLA ......... posiciones de valvula disponibles: corre cada una y
%                       marca las que cumplen V_MAX
%    Q_EVAL ........... perdidas y NPSH para un Q dado que no es el de
%                       funcionamiento (2023 jul P1a: NPSHd con Q = 1.5 L/s)
%    T_AGUA ........... C: (patm - pv(T))/gamma de tabla; vector -> tabla de NPSHd
%                       a cada T (2025 feb 2)
%    Tobera ........... imprime la presion ANTES de la tobera (2018 dic)
%    MANOMETROS+D_MAN . imprime perdidas y K globales de succion e impulsion
%                       deducidos de las lecturas (2018 jul)
%
%  NO USAR / NO CUBRE
%    - bifurcaciones a ramas DISTINTAS o a depositos a distinta cota
%    - presion minima admisible en un punto intermedio de la impulsion (2025 feb 1)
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
NB     = 4;             % cantidad de bombas
CONFIG = 'paralelo';            % [] = lo decide el script | 'serie' | 'paralelo' (si la letra lo impone)

% --- curva(s) de catalogo: Q en m3/s, H en m, eta en %, NPSHr en m ---
B = {};
B{1}.Q     = [0 1.5 3 4.5 6 7.5 9 10.5]/1000;   % los datos de la tabla ya estan en m3/s si esta en L/s poner /1000 al final 
B{1}.H     = [52 51 49 46 42 37 31 23];
B{1}.eta   = [0 30 53 64 67 65 58 43];
B{1}.NPSHr = [1.3 1.6 2.1 2.8 3.6 4.5 5.5 6.6];
% B{2}.Q = [...]/1000;  B{2}.H = [...];  B{2}.eta = [...];  B{2}.NPSHr = [...];
%   ^ SOLO si la bomba 2 es distinta (si no se carga, se copia la B{1})

% --- punto 1 y succion ---
z1    = -2;             % cota de la superficie libre o del manometro (m)
p1    = [];             % [] = tanque/rio abierto | lectura del MANOMETRO de succion (kPa rel.)
p1_tanque = 0;          % si p1 = []: presion sobre la superficie del tanque de succion (kPa rel.)
SUCC_INDIV = false;     % true: en PARALELO cada bomba tiene SU succion (Ls, Ds, ks de abajo)
Ls    = 5;              % largo de succion (m)
Ds    = 0.1;          % diametro de succion (m)
ks    = 2;              % suma de k localizadas en la succion
eps_s = 0.009/1000;        % rugosidad absoluta succion (m)

% --- bomba(s) ---
zB    = 1;              % cota del eje de la(s) bomba(s) (m) -> NPSH

% --- punto 2 e impulsion ---
z2    = 8;            % cota de la superficie libre / de la tobera (m)
p2    = 15*9.81;              % presion RELATIVA en el punto 2 (kPa) de m.c.a a KPa es *9.81
Li    = 200;             % largo de impulsion (m)
Di    = 0.1;          % diametro de impulsion (m)
ki    = 3;              % suma de k localizadas en la impulsion
kv    = 0;              % valvula (se suma a ki)
eps_i = 0.009/1000;        % rugosidad absoluta impulsion (m)
K_SAL = 1;              % si no hay tanque a la salida poner 1 suma el cinetico en ese punto
D_TOBERA = [];          % [] = llega a un tanque | diametro de la tobera (m) -> chorro
N_RAMAS  = 1;           % >1: la impulsion se abre en N ramas IGUALES al final
Lr = [];  Dr = [];  kr = 0;  eps_r = 0.05e-3;   % datos de UNA rama (si N_RAMAS > 1)

% --- preguntas extra (dejar [] si no las piden) ---
Q_OBJETIVO = [];        % m3/s: caudal que se quiere lograr ...
INCOGNITA  = [];      % ... ajustando: 'kv' (valvula) | 'z2' (cota max) | 'z1' | 'p2' | 'p1'
V_MAX      = [];        % m/s en la caneria de salida -> Q_OBJETIVO = V_MAX*A
KV_TABLA   = [];        % kv de las posiciones de valvula disponibles (con V_MAX)
MANOMETROS = [];        % [pA pB] en kPa relativas, a la entrada/salida de la(s)
                        % bomba(s), misma cota y diametro -> H = (pB-pA)/gam
D_MAN      = [];        % diametro donde estan los manometros (m) -> v para NPSHd
MAN_IMP    = [];        % [p (kPa) z (m)]: UN manometro a la salida de la(s) bomba(s), en Di
LIMITE_CAV = '';        % '' | 'z1' | 'zB' | 'z2' | 'p1' | 'p2' | 'p_tanque' | 'Ls' | 'kv' -> NPSHd = NPSHr
LIM_Q_FIJO = false;     % true: el Q no cambia al mover ese parametro
L_TOTAL    = [];        % con LIMITE_CAV = 'Ls': Ls + Li = L_TOTAL
Q_EVAL     = [];        % m3/s: perdidas y NPSH para ese Q (no el de funcionamiento)
T_AGUA     = [];        % C: (patm-pv)/gamma de tabla; vector -> tabla NPSHd por T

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

function d = dS_bomba(b, q)
  % perdida en la succion PROPIA de una bomba (SUCC_INDIV); 0 si no tiene
  d = zeros(size(q));
  if ~isfield(b, 'Ps') || isempty(b.Ps), return; end
  S = b.Ps;
  for i = 1:numel(q)
    v = q(i)/(pi*S.Ds^2/4);
    f = f_colebrook(abs(v)*S.Ds/S.nu, S.eps_s/S.Ds);
    d(i) = (f*S.Ls/S.Ds + S.ks)*v^2/(2*S.g);
  end
end

function h = Hn(b, q)
  % carga que la bomba entrega al NUDO comun (descontada su succion propia)
  h = Hb(b, q) - dS_bomba(b, q);
end

function q = Qb_de_H(b, h)
  % caudal que da UNA bomba contra una carga h (0 si no llega: retencion)
  qtop = 1.5*max(b.Q);
  if isfield(b, 'Ps') && ~isempty(b.Ps)
    qq = linspace(0, qtop, 121);  hh = Hn(b, qq);
    [hpk, ipk] = max(hh);  qpk = qq(ipk);
  else
    [hpk, ipk] = max(b.H);  qpk = b.Q(ipk);
  end
  if h >= hpk, q = 0; return; end
  if h <= Hn(b, qtop), q = qtop; return; end
  q = fzero(@(x) Hn(b, x) - h, [qpk qtop]);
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
      hlo = min(cellfun(@(b) Hn(b, 1.5*max(b.Q)), B));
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
  if P.SUCC_INDIV
    I.dS = 0;                 % la succion de cada bomba va en su curva (Hn)
  else
    I.dS = (I.fs*P.Ls/P.Ds + P.ks)*I.vs^2/(2*P.g);
  end
  I.dI = (I.fi*P.Li/P.Di + P.ki + P.kv)*I.vi^2/(2*P.g);
  % --- ramas iguales al final de la impulsion ---
  if P.N_RAMAS > 1
    qfin = Q/P.N_RAMAS;  Dfin = P.Dr;
    I.vr = qfin/(pi*P.Dr^2/4);
    I.fr = f_colebrook(I.vr*P.Dr/P.nu, P.eps_r/P.Dr);
    I.dR = (I.fr*P.Lr/P.Dr + P.kr)*I.vr^2/(2*P.g);
    vfin = I.vr;
  else
    qfin = Q;  Dfin = P.Di;  I.vr = NaN;  I.fr = NaN;  I.dR = 0;  vfin = I.vi;
  end
  I.vfin = vfin;
  if strcmp(P.ORIGEN, 'manometro'), I.h1v = I.vs^2/(2*P.g); else, I.h1v = 0; end
  if strcmp(P.DESCARGA, 'chorro')
    Dt = P.D_TOBERA;  if isempty(Dt), Dt = Dfin; end
    I.vt = qfin/(pi*Dt^2/4);  I.hsal = I.vt^2/(2*P.g);
    I.p_tob = gam*(I.vt^2 - vfin^2)/(2*P.g)/1000;  % kPa antes de la tobera (misma cota, sin perdida)
  else
    I.vt = vfin;  I.hsal = P.K_SAL*vfin^2/(2*P.g);  I.p_tob = NaN;
  end
  I.Hest = (P.z2 + P.p2*1000/gam) - (P.z1 + P.p1*1000/gam);   % desnivel estatico
  I.HA   = P.z1 + P.p1*1000/gam + I.h1v - I.dS;
  I.Hm   = I.Hest - I.h1v + I.dS + I.dI + I.dR + I.hsal;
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
  elseif numel(P.D_MAN) == 2
    % manometros en diametros DISTINTOS: H = (pB-pA)/gam + (vB^2 - vA^2)/2g depende de Q
    F = @(q) Heq_de_Q(q, B, CONFIG) - H_man(q, P);
    if F(1e-7) <= 0, R.ok = false; R.aviso = 'la H medida supera la H a Q=0'; return; end
    if F(qb) > 0, R.ok = false; R.aviso = 'no corta la curva de la bomba'; return; end
    R.Q = fzero(F, [1e-7 qb]);
    R.H = H_man(R.Q, P);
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
  R = por_bomba(R, P, B, CONFIG);
end

function h = H_man(q, P)
  % H entre manometros [pA pB] con D_MAN = [DA DB]
  gam = P.rho*P.g;
  vA = q/(pi*P.D_MAN(1)^2/4);  vB = q/(pi*P.D_MAN(end)^2/4);
  h = (P.MANOMETROS(2) - P.MANOMETROS(1))*1000/gam + (vB^2 - vA^2)/(2*P.g);
end

function R = por_bomba(R, P, B, CONFIG)
  % completa R (ya tiene Q, H, I) con Q, H, eta, P, NPSHr y NPSHd de cada bomba
  gam = P.rho*P.g;  nb = numel(B);
  if ~isfield(R, 'aviso'), R.aviso = ''; end
  R.Qk = zeros(1, nb);  R.Hk = R.Qk;  R.dSk = R.Qk;
  for k = 1:nb
    if strcmp(CONFIG, 'paralelo')
      R.Qk(k) = Qb_de_H(B{k}, R.H);
      if isfield(B{k}, 'Ps') && ~isempty(B{k}.Ps)
        R.Hk(k) = Hb(B{k}, R.Qk(k));               % H propia (en el nudo llega Hk - dS_k)
      else
        R.Hk(k) = R.H;
      end
    else
      R.Qk(k) = R.Q;  R.Hk(k) = Hb(B{k}, R.Q);
    end
    R.dSk(k)   = dS_bomba(B{k}, R.Qk(k));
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
    if isempty(P.D_MAN), DA = P.Ds; else, DA = P.D_MAN(1); end   % sin D_MAN: manometro A en la succion
    vA = R.Q/(pi*DA^2/4);
    base = P.HATM_PV + P.MANOMETROS(1)*1000/gam + vA^2/(2*P.g);
  end
  if strcmp(CONFIG, 'serie')
    R.NPSHd = base + [0 cumsum(R.Hk(1:end-1))];   % cada bomba recibe lo que gano la anterior
  else
    R.NPSHd = base - R.dSk;                        % con SUCC_INDIV cada una resta su succion
  end
end

function imprimir_npshd(R, B, CONFIG, P)
  % imprime la ecuacion de NPSHd con cada termino reemplazado (mismo calculo que por_bomba)
  gam = P.rho*P.g;  I = R.I;  nb = numel(B);
  printf(' CALCULO DEL NPSH DISPONIBLE (energia absoluta a la entrada de la bomba por encima de pv)\n');
  if isempty(P.MANOMETROS)
    printf('   NPSHd = (patm - pv)/gamma + (z1 - zB) + p1/gamma + v1^2/2g - dS\n');
    printf('     (patm - pv)/gamma = %.3f m   presion atmosferica menos presion de vapor (en m.c.a.)\n', P.HATM_PV);
    printf('     z1 - zB = %.2f - (%.2f) = %.3f m   nivel del punto 1 respecto al eje de la bomba (<0: bomba aspira)\n', ...
           P.z1, P.zB, P.z1 - P.zB);
    printf('     p1/gamma = %.3f m   (%s)\n', P.p1*1000/gam, ...
           ifelse_str(strcmp(P.ORIGEN, 'manometro'), 'lectura del manometro de succion', 'presion sobre el tanque de succion, 0 si es abierto'));
    printf('     v1^2/2g = %.4f m   (%s)\n', I.h1v, ...
           ifelse_str(strcmp(P.ORIGEN, 'manometro'), 'velocidad en la caneria de succion', 'tanque: v1 = 0'));
    if P.SUCC_INDIV
      printf('     dS = succion propia de cada bomba (ver dS_k abajo)\n');
    else
      Re = I.vs*P.Ds/P.nu;
      printf('     dS = (f Ls/Ds + ks) vs^2/2g = (%.4f*%.4g/%.4g + %.4g) * %.3f^2/(2*%.2f) = %.4f m\n', ...
             I.fs, P.Ls, P.Ds, P.ks, I.vs, P.g, I.dS);
      printf('          vs = Q/(pi Ds^2/4) = %.5f/(pi*%.4g^2/4) = %.3f m/s   Re = %.0f   f Colebrook con eps/D = %.2e\n', ...
             R.Q, P.Ds, I.vs, Re, P.eps_s/P.Ds);
      if strcmp(CONFIG, 'paralelo') && nb > 1
        printf('          (paralelo: la succion es COMUN -> va con el Q TOTAL = %.3f L/s; el NPSHr con el Q de cada bomba)\n', R.Q*1000);
      end
    end
    base = P.HATM_PV + (P.z1 - P.zB) + P.p1*1000/gam + I.h1v - I.dS;
    printf('   NPSHd = %.3f + (%.3f) + %.3f + %.4f - %.4f = %.3f m\n', ...
           P.HATM_PV, P.z1 - P.zB, P.p1*1000/gam, I.h1v, I.dS, base);
  else
    if isempty(P.D_MAN), DA = P.Ds; else, DA = P.D_MAN(1); end   % sin D_MAN: manometro A en la succion
    vA = R.Q/(pi*DA^2/4);  pA = P.MANOMETROS(1)*1000/gam;
    printf('   NPSHd = (patm - pv)/gamma + pA/gamma + vA^2/2g   (manometro A a la entrada, a la cota del eje)\n');
    printf('     (patm - pv)/gamma = %.3f m;  pA/gamma = %.4g*1000/%.0f = %.3f m;  vA = %.3f m/s -> vA^2/2g = %.4f m\n', ...
           P.HATM_PV, P.MANOMETROS(1), gam, pA, vA, vA^2/(2*P.g));
    base = P.HATM_PV + pA + vA^2/(2*P.g);
    printf('   NPSHd = %.3f + %.3f + %.4f = %.3f m\n', P.HATM_PV, pA, vA^2/(2*P.g), base);
  end
  if strcmp(CONFIG, 'serie') && nb > 1
    printf('   serie: la bomba k recibe ademas la H de las anteriores -> NPSHd_k = NPSHd_1 + sum(H_1..H_k-1)\n');
  end
  for k = 1:nb
    extra = '';
    if strcmp(CONFIG, 'serie') && k > 1
      extra = sprintf(' (= %.3f + %.3f)', base, sum(R.Hk(1:k-1)));
    elseif R.dSk(k) > 0
      extra = sprintf(' (= %.3f - dS_%d %.3f)', base, k, R.dSk(k));
    end
    printf('   Bomba %d: NPSHd = %.3f m%s  vs  NPSHr = %.3f m (curva, Q = %.3f L/s) -> %s\n', k, R.NPSHd(k), extra, ...
           R.NPSHr(k), R.Qk(k)*1000, ifelse_str(R.NPSHd(k) < R.NPSHr(k), 'NPSHd < NPSHr: CAVITA', ...
           sprintf('NPSHd >= NPSHr: no cavita (margen %.2f m)', R.NPSHd(k) - R.NPSHr(k))));
  end
end

function m = margen_cavitacion(P, B, CONFIG)
  % NPSHd - NPSHr de la bomba mas comprometida (para buscar cotas limite)
  R = resolver(P, B, CONFIG);
  m = min(R.NPSHd - R.NPSHr);
end

function P = poner_par(P, nombre, x)
  % cambia UN parametro de la instalacion (para LIMITE_CAV)
  switch nombre
    case 'p_tanque', P.p1 = x;  P.p2 = x;          % mismo tanque (recirculacion)
    case 'Ls'
      P.Ls = x;
      if ~isempty(P.L_TOTAL), P.Li = P.L_TOTAL - x; end
    otherwise, P.(nombre) = x;                     % z1, zB, z2, p1, p2, kv
  end
end

function m = margen_lim(x, nombre, P, B, CONFIG, Qfijo)
  % NPSHd - NPSHr minimo con el parametro = x (NaN si no hay punto de funcionamiento)
  m = NaN;
  try
    P2 = poner_par(P, nombre, x);
    if Qfijo
      R = resolver(P, B, CONFIG);  if ~R.ok, return; end
      R.I = instalacion(R.Q, P2);  R = por_bomba(R, P2, B, CONFIG);
    else
      R = resolver(P2, B, CONFIG);  if ~R.ok, return; end
    end
    m = min(R.NPSHd - R.NPSHr);
  catch
  end
end

function x = raiz_cercana(f, x0, lo, hi)
  % raiz de f en [lo hi] mas cercana a x0 (barrido + fzero en el cambio de signo)
  xs = linspace(lo, hi, 161);  fs = arrayfun(f, xs);
  x = NaN;  dmin = Inf;
  for i = 1:numel(xs)-1
    if isnan(fs(i)) || isnan(fs(i+1)) || sign(fs(i)) == sign(fs(i+1)), continue; end
    xr = fzero(f, [xs(i) xs(i+1)]);
    if abs(xr - x0) < dmin, dmin = abs(xr - x0); x = xr; end
  end
end

function h = hatm_pv(T, gam)
  % (patm - pv)/gamma (m) a temperatura T (C), patm = 101.325 kPa
  Tt = [0 5 10 15 20 25 30 35 40 50 60];
  pv = [0.611 0.872 1.228 1.705 2.339 3.169 4.246 5.628 7.384 12.35 19.94];   % kPa
  h = (101.325 - interp1(Tt, pv, T))*1000/gam;
end

function r = res_man_imp(Q, P, B, CONFIG, MI)
  % HA + H_bomba(Q) - (z + p/gam + vi^2/2g) en el manometro de impulsion
  gam = P.rho*P.g;  I = instalacion(Q, P);
  r = I.HA + Heq_de_Q(Q, B, CONFIG) - (MI(2) + MI(1)*1000/gam + I.vi^2/(2*P.g));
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
gam = rho*g;
HATM_PV_T = [];
if ~isempty(T_AGUA)
  HATM_PV_T = arrayfun(@(t) hatm_pv(t, gam), T_AGUA);
  if isscalar(T_AGUA)
    HATM_PV = HATM_PV_T;
    printf('T_AGUA = %g C -> (patm - pv)/gamma = %.3f m (tabla de pv)\n', T_AGUA, HATM_PV);
  end
end
if ~isempty(MAN_IMP) && ~isempty(MANOMETROS)
  error('MAN_IMP y MANOMETROS son excluyentes: cargar uno solo');
end
if SUCC_INDIV
  if isempty(CONFIG), CONFIG = 'paralelo'; end
  if ~strcmp(CONFIG, 'paralelo'), error('SUCC_INDIV solo vale con CONFIG = ''paralelo'''); end
end
if isempty(p1)
  ORIGEN = 'tanque';     p1 = p1_tanque;
  if p1_tanque == 0
    c1 = 'succion desde TANQUE abierto (v1 = 0)';
  else
    c1 = sprintf('succion desde TANQUE a presion p = %g kPa (v1 = 0)', p1_tanque);
  end
  q1 = 'p1 = []';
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
           'SUCC_INDIV',SUCC_INDIV, 'N_RAMAS',N_RAMAS, 'kr',kr, 'eps_r',eps_r);
P.MANOMETROS = MANOMETROS;                       % (aparte: struct() con [] da struct vacio)
P.D_MAN = D_MAN;  P.D_TOBERA = D_TOBERA;  P.Lr = Lr;  P.Dr = Dr;  P.L_TOTAL = L_TOTAL;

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
if SUCC_INDIV                                    % succion propia de cada bomba
  for k = 1:numel(B)
    B{k}.Ps = struct('Ls',Ls, 'Ds',Ds, 'ks',ks, 'eps_s',eps_s, 'g',g, 'nu',nu);
  end
end

R = resolver(P, B, CONFIG);

% ---- MAN_IMP: un manometro en la impulsion fija el caudal ----
Q_man = [];
if ~isempty(MAN_IMP)
  fmi = @(q) res_man_imp(q, P, B, CONFIG, MAN_IMP);
  qb_ = 1.5*Qcap(B, CONFIG);
  if fmi(1e-7) <= 0 || fmi(qb_) >= 0
    error('MAN_IMP: la lectura no corta la curva de la bomba (revisar p, z, z1)');
  end
  Q_man = fzero(fmi, [1e-7 qb_]);
  Q_OBJETIVO = Q_man;                            % la INCOGNITA cierra la instalacion
end

% ---- V_MAX: el caudal maximo lo fija la velocidad en la caneria de salida ----
A_sal = [];
if ~isempty(V_MAX)
  if N_RAMAS > 1, A_sal = N_RAMAS*pi*Dr^2/4; else, A_sal = pi*Di^2/4; end
  if isempty(Q_OBJETIVO), Q_OBJETIVO = V_MAX*A_sal; end
end

% ---- Q objetivo: kv / z2 / z1 / p2 / p1 que hace falta ----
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
    case 'p2', P2.p2 = P.p2 + res*gam/1000;          val_obj = P2.p2;
    case 'p1', P2.p1 = P.p1 - res*gam/1000;          val_obj = P2.p1;
    otherwise, error('INCOGNITA desconocida: %s', INCOGNITA);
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
    if ~P.SUCC_INDIV
      printf('\n   ECUACIONES DE LA INSTALACION\n');
      printf('   Hm = H2 + dI + dR + h_salida - (H1 - dS)\n');
      printf('   H1 = z1 + p1/(rho*g) + v1^2/(2*g)\n');
      printf('   H2 = z2 + p2/(rho*g)\n');
      printf('   dS = (ks + fs*Ls/Ds)*Q^2/(2*g*As^2)\n');
      printf('   dI = (ki + kv + fi*Li/Di)*Q^2/(2*g*Ai^2)\n');
      printf('   dH_total = dS + dI + dR + h_salida\n');
      printf('\n   SIGNIFICADO Y DATOS DE LOS TERMINOS\n');
      printf('   Hm: carga de la bomba; H1 y H2: carga en los puntos 1 y 2 (m).\n');
      printf('   dS: perdida de succion; dI: perdida de impulsion (m).\n');
      printf('   z1 = %.3f m; z2 = %.3f m; p1 = %.3f kPa; p2 = %.3f kPa (presiones manometricas).\n', P.z1, P.z2, P.p1, P.p2);
      printf('   En las ecuaciones p/(rho*g), convertir kPa a Pa multiplicando por 1000.\n');
      printf('   rho = %.1f kg/m3; g = %.3f m/s2; Q = %.5f m3/s.\n', P.rho, P.g, R.Q);
      printf('   Ls = %.3f m; Ds = %.3f m; ks = %.3f (succion).\n', P.Ls, P.Ds, P.ks);
      printf('   Li = %.3f m; Di = %.3f m; ki = %.3f; kv = %.3f (impulsion y valvula).\n', P.Li, P.Di, P.ki, P.kv);
      printf('   As = pi*Ds^2/4 = %.6f m2; Ai = pi*Di^2/4 = %.6f m2.\n', pi*P.Ds^2/4, pi*P.Di^2/4);
      printf('   fs, fi: factores de Darcy, calculados con Reynolds y Colebrook para cada Q.\n');
      printf('   dR: perdida en ramas; h_salida: perdida de salida o carga de velocidad del chorro.\n');
      printf('\n   DESARROLLO PARA EL CAUDAL DE ESTA CORRIDA\n');
      printf('   dS(Q) = (ks + fs*Ls/Ds)*Q^2/(2*g*As^2)\n');
      printf('         = (%.4g + fs*%.4g/%.4g)*Q^2/(2*%.4g*%.6g^2)\n', P.ks, P.Ls, P.Ds, P.g, pi*P.Ds^2/4);
      printf('   dI(Q) = (ki + kv + fi*Li/Di)*Q^2/(2*g*Ai^2)\n');
      printf('         = (%.4g + %.4g + fi*%.4g/%.4g)*Q^2/(2*%.4g*%.6g^2)\n', P.ki, P.kv, P.Li, P.Di, P.g, pi*P.Di^2/4);
      printf('   En Q = %.5f m3/s: fs = %.5f, fi = %.5f, dS = %.4f m, dI = %.4f m.\n', R.Q, I.fs, I.fi, I.dS, I.dI);
      if strcmp(P.DESCARGA, 'tanque')
        printf('   Salida al tanque: dSalida = K_SAL*vi^2/(2*g) = %.4g*%.4g^2/(2*%.4g) = %.4f m.\n', P.K_SAL, I.vi, P.g, I.hsal);
      end
      if P.N_RAMAS > 1
        printf('   Ramas iguales: dR = (kr + fr*Lr/Dr)*(Q/N_RAMAS)^2/(2*g*Ar^2) = %.4f m.\n', I.dR);
      end
      if strcmp(P.DESCARGA, 'chorro')
        printf('   Chorro: h_salida = vt^2/(2*g) = %.4f m.\n', I.hsal);
      end
      printf('   Perdida total = dS + dI + dR + dSalida = %.4f m.\n', I.dS + I.dI + I.dR + I.hsal);
      printf('   H1 = %.4f m; H2 = %.4f m; Hm = %.4f m.\n\n', ...
             P.z1 + P.p1*1000/(P.rho*P.g) + I.h1v, P.z2 + P.p2*1000/(P.rho*P.g), I.Hm);
    end
    if P.N_RAMAS > 1
      printf('   %d ramas  : Q/rama = %.3f L/s  vr = %.3f m/s  f = %.4f  perdida dR = %.3f m\n', ...
             P.N_RAMAS, R.Q/P.N_RAMAS*1000, I.vr, I.fr, I.dR);
    end
    if strcmp(P.DESCARGA, 'chorro')
      printf('   chorro   : vt = %.3f m/s  vt^2/2g = %.3f m\n', I.vt, I.hsal);
      if abs(I.p_tob) > 1e-6
        printf('   presion ANTES de la tobera = gam (vt^2 - v^2)/2g = %.2f kPa  (%.3f m)  [v = %.3f m/s]\n', ...
               I.p_tob, I.p_tob*1000/(P.rho*P.g), I.vfin);
      end
    elseif I.hsal > 0
      printf('   salida al tanque: K_SAL v^2/2g = %.3f m\n', I.hsal);
    end
    if I.h1v > 0, printf('   (punto 1 manometro: resta vs^2/2g = %.3f m)\n', I.h1v); end
    printf('   HA (entrada bomba) = %.3f m    Hm = Hest + perdidas = %.2f + %.2f\n', ...
           I.HA, I.Hest, I.Hm - I.Hest);
    printf('   K succion = %.1f   K impulsion (+ramas +salida) = %.1f   (dH = K Q^2, Q en m3/s)\n', ...
           I.dS/R.Q^2, (I.dI + I.dR + I.hsal)/R.Q^2);
  else
    gam = P.rho*P.g;
    if numel(P.D_MAN) == 2
      printf('   (H de los manometros: H = (pB - pA)/gamma + (vB^2 - vA^2)/2g)\n');
    else
      printf('   (H de los manometros: H = (pB - pA)/gamma)\n');
    end
    if ~isempty(P.D_MAN)
      vA = R.Q/(pi*P.D_MAN(1)^2/4);  vB = R.Q/(pi*P.D_MAN(end)^2/4);
      pA = P.MANOMETROS(1)*1000/gam;  pB = P.MANOMETROS(2)*1000/gam;
      hfs = (P.z1 + P.p1*1000/gam + I.h1v) - (P.zB + pA + vA^2/(2*P.g));
      hfi = (P.zB + pB + vB^2/(2*P.g)) - (P.z2 + P.p2*1000/gam);
      if strcmp(P.DESCARGA, 'chorro'), hfi = hfi - I.hsal; end   % el chorro se lleva vt^2/2g
      printf('   con los manometros a la cota zB = %.2f m:\n', P.zB);
      printf('   perdida succion  1->A = %.3f m   K global succion  = %.2f\n', hfs, hfs/R.Q^2);
      printf('   perdida impulsion B->2 = %.3f m  K global impulsion = %.2f  (%s)\n', ...
             hfi, hfi/R.Q^2, ifelse_str(strcmp(P.DESCARGA,'chorro'), 'sin el vt^2/2g del chorro', 'incluye salida'));
      printf('   (dH = K Q^2 con Q TOTAL en m3/s; vA = %.3f  vB = %.3f m/s)\n', vA, vB);
      % k localizado de la succion que cierra con los manometros (2024 feb P3)
      vs = R.Q/(pi*P.Ds^2/4);  fs = f_colebrook(vs*P.Ds/P.nu, P.eps_s/P.Ds);
      printf('   k_s equivalente = dS/(vs^2/2g) - f Ls/Ds = %.3f   (f = %.4f, vs = %.3f m/s, Re = %.0f)\n', ...
             hfs/(vs^2/(2*P.g)) - fs*P.Ls/P.Ds, fs, vs, vs*P.Ds/P.nu);
      printf('     ^ solo tiene sentido si Ls, Ds y eps_s cargados son los REALES de la succion\n');
    end
  end
  if any(R.dSk > 0)
    printf('   succion PROPIA de cada bomba: dS_k = %s m\n', sprintf('%.3f ', R.dSk));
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
  % --- desarrollo del calculo de potencia ---
  gamP = P.rho*P.g;
  printf(' CALCULO DE POTENCIA   P = gamma*Q*H/eta   (gamma = rho*g = %.0f*%.2f = %.0f N/m3; Q m3/s; H m; eta en tanto por 1)\n', ...
         P.rho, P.g, gamP);
  for k = 1:numel(B)
    printf('   Bomba %d: P = %.0f * %.5f * %.2f / %.3f = %.0f W = %.2f kW   (Q, H de ESA bomba; eta de su curva a Q = %.3f L/s)\n', ...
           k, gamP, R.Qk(k), R.Hk(k), R.etak(k)/100, R.Pk(k), R.Pk(k)/1000, R.Qk(k)*1000);
  end
  Putil = gamP*R.Q*R.H;  Ptot = sum(R.Pk);
  if numel(B) > 1
    printf('   Sistema: P consumida = suma de las bombas = %s%.2f = %.2f kW\n', ...
           sprintf('%.2f + ', R.Pk(1:end-1)/1000), R.Pk(end)/1000, Ptot/1000);
    printf('            (%s)\n', ifelse_str(strcmp(CONFIG, 'serie'), ...
           'serie: mismo Q en todas, las H se suman', 'paralelo: misma H en todas, los Q se suman'));
  else
    printf('   Sistema: P consumida = la de la bomba = %.2f kW\n', Ptot/1000);
  end
  printf('   Sistema: P util (hidraulica) = gamma*Q*H = %.0f * %.5f * %.2f = %.0f W = %.2f kW\n', ...
         gamP, R.Q, R.H, Putil, Putil/1000);
  printf('   Sistema: eta global = P util / P consumida = %.2f / %.2f = %.1f %%\n', ...
         Putil/1000, Ptot/1000, 100*Putil/Ptot);
  % --- desarrollo del NPSH disponible ---
  imprimir_npshd(R, B, CONFIG, P);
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

if isempty(MAN_IMP)
  imprimir_pf(R, B, CONFIG, P, ~isempty(MANOMETROS));
else
  printf('---------------------------------------------------------------\n');
  printf(' MANOMETRO EN LA IMPULSION: p = %g kPa a la cota %g m (diametro Di)\n', MAN_IMP(1), MAN_IMP(2));
  printf('   HA + H_bomba(Q) = z + p/gam + vi^2/2g  ->  Q = %.3f L/s, H = %.2f m\n', ...
         Q_man*1000, Heq_de_Q(Q_man, B, CONFIG));
  printf('   (el %s cargado (%g) era provisorio: el que cierra va abajo)\n', INCOGNITA, P.(INCOGNITA));
end

if ~isempty(V_MAX)
  printf('---------------------------------------------------------------\n');
  printf(' V_MAX = %.2f m/s en la salida (A = %.4e m2) -> Q maximo = %.3f L/s\n', ...
         V_MAX, A_sal, V_MAX*A_sal*1000);
  if R.ok
    printf('   con kv = %g: Q = %.3f L/s, v = %.3f m/s -> %s\n', kv, R.Q*1000, R.Q/A_sal, ...
           ifelse_str(R.Q/A_sal <= V_MAX, 'CUMPLE', 'NO CUMPLE: hay que estrangular'));
  end
  if ~isempty(KV_TABLA)
    printf('   posiciones de valvula disponibles:\n');
    printf('      kv    |  Q (L/s) |  H (m) | v (m/s) | NPSHd-NPSHr | cumple V_MAX\n');
    kv_ok = [];
    for kvi = KV_TABLA
      Pk = P;  Pk.kv = kvi;  Rk = resolver(Pk, B, CONFIG);
      if ~Rk.ok, printf('   %7.2f  | %s\n', kvi, Rk.aviso); continue; end
      vk = Rk.Q/A_sal;
      printf('   %7.2f  | %8.3f | %6.2f | %7.3f | %11.2f | %s\n', kvi, Rk.Q*1000, Rk.H, vk, ...
             min(Rk.NPSHd - Rk.NPSHr), ifelse_str(vk <= V_MAX, 'si', 'no'));
      if vk <= V_MAX && isempty(kv_ok), kv_ok = kvi; end
    end
    if ~isempty(kv_ok)
      printf('   -> la PRIMERA (mas abierta) que cumple es kv = %g:\n', kv_ok);
      Pk = P;  Pk.kv = kv_ok;  imprimir_pf(resolver(Pk, B, CONFIG), B, CONFIG, Pk, false);
    else
      printf('   -> ninguna posicion de la tabla cumple V_MAX\n');
    end
  end
end

if hay_obj
  printf('---------------------------------------------------------------\n');
  printf(' Q OBJETIVO = %.3f L/s  -> H del conjunto en ese Q = %.2f m\n', Q_OBJETIVO*1000, Hreq);
  switch INCOGNITA
    case 'p2'
      printf(' p2 = %.2f kPa  (%.4g Pa, %.3f m)   (para que el caudal sea Q_OBJETIVO)\n', ...
             val_obj, val_obj*1000, val_obj*1000/gam);
    case 'p1'
      printf(' p1 = %.2f kPa  (%.4g Pa, %.3f m)   (para que el caudal sea Q_OBJETIVO)\n', ...
             val_obj, val_obj*1000, val_obj*1000/gam);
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

% la instalacion "real" para las preguntas de abajo (con MAN_IMP es la que cerro)
Pf = P;  Rf = R;
if ~isempty(MAN_IMP) && hay_obj && R2.ok, Pf = P2;  Rf = R2; end

% ---- LIMITE_CAV: valor del parametro que hace NPSHd = NPSHr ----
if ~isempty(LIMITE_CAV)
  printf('---------------------------------------------------------------\n');
  nom = LIMITE_CAV;
  if strcmp(nom, 'p_tanque'), x0 = Pf.p1; else, x0 = Pf.(nom); end
  switch nom
    case {'z1', 'zB', 'z2'}, lo = x0 - 40;  hi = x0 + 40;
    case {'p1', 'p2', 'p_tanque'}, lo = max(x0 - 500, -100);  hi = x0 + 500;
    case 'Ls'
      lo = 0.01;
      if ~isempty(L_TOTAL), hi = L_TOTAL - 0.01; else, hi = 20*max(x0, 1); end
    case 'kv', lo = 0;  hi = max(200, 20*x0);
    otherwise, error('LIMITE_CAV desconocido: %s', nom);
  end
  fl = @(x) margen_lim(x, nom, Pf, B, CONFIG, LIM_Q_FIJO);
  xl = raiz_cercana(fl, x0, lo, hi);
  printf(' LIMITE DE CAVITACION moviendo %s (Q %s)\n', nom, ...
         ifelse_str(LIM_Q_FIJO, 'FIJO en el de funcionamiento', 'recalculado en cada valor'));
  if isnan(xl)
    printf('   no hay cambio de signo de NPSHd - NPSHr en [%g, %g]\n', lo, hi);
  else
    dx = 1e-3*max(1, abs(xl));
    lado = ifelse_str(fl(xl + dx) > 0, 'MINIMO', 'MAXIMO');
    unid = ifelse_str(any(strcmp(nom, {'p1','p2','p_tanque'})), 'kPa', ifelse_str(strcmp(nom,'kv'), '', 'm'));
    printf('   %s %s = %.3f %s   (actual: %.3f; margen actual %.2f m)\n', nom, lado, xl, unid, x0, fl(x0));
    if any(strcmp(nom, {'p1','p2','p_tanque'}))
      printf('   = %.4g Pa = %.3f m de columna\n', xl*1000, xl*1000/gam);
    end
    if strcmp(nom, 'Ls') && ~isempty(L_TOTAL)
      printf('   -> Li = L_TOTAL - Ls = %.3f m\n', L_TOTAL - xl);
    end
    Pl = poner_par(Pf, nom, xl);
    if LIM_Q_FIJO
      Rl = Rf;  Rl.I = instalacion(Rf.Q, Pl);  Rl = por_bomba(Rl, Pl, B, CONFIG);
    else
      Rl = resolver(Pl, B, CONFIG);
    end
    printf('   en el limite: Q = %.3f L/s, NPSHd = [%s] m, NPSHr = [%s] m  (una por bomba)\n', Rl.Q*1000, ...
           strtrim(sprintf('%.3f ', Rl.NPSHd)), strtrim(sprintf('%.3f ', Rl.NPSHr)));
  end
end

% ---- Q_EVAL: perdidas y NPSH a un caudal dado ----
if ~isempty(Q_EVAL) && isempty(MANOMETROS)
  printf('---------------------------------------------------------------\n');
  printf(' EVALUACION CON Q = %.3f L/s (no es el de funcionamiento)\n', Q_EVAL*1000);
  Rq.ok = true;  Rq.aviso = '';  Rq.Q = Q_EVAL;  Rq.H = Heq_de_Q(Q_EVAL, B, CONFIG);
  Rq.I = instalacion(Q_EVAL, Pf);  Rq = por_bomba(Rq, Pf, B, CONFIG);
  printf('   (H mostrada = H de la bomba en ese Q; Hm de la instalacion = %.2f m)\n', Rq.I.Hm);
  imprimir_pf(Rq, B, CONFIG, Pf, false);
end

% ---- T_AGUA vector: NPSHd a cada temperatura ----
if numel(T_AGUA) > 1 && Rf.ok
  printf('---------------------------------------------------------------\n');
  printf(' NPSH DISPONIBLE SEGUN LA TEMPERATURA (mismo Q = %.3f L/s)\n', Rf.Q*1000);
  printf('   T (C) | (patm-pv)/gam (m) | NPSHd (m)            | NPSHr (m)            | cavita?\n');
  for i = 1:numel(T_AGUA)
    nd = Rf.NPSHd - HATM_PV + HATM_PV_T(i);
    printf('   %5.1f | %17.3f | %-20s | %-20s | %s\n', T_AGUA(i), HATM_PV_T(i), ...
           sprintf('%.3f ', nd), sprintf('%.3f ', Rf.NPSHr), ...
           ifelse_str(any(nd < Rf.NPSHr), 'SI', 'no'));
  end
end
printf('===============================================================\n\n');


%% ======================= JUSTIFICACION (como se hizo) ====================
% Solo explica con los numeros de esta corrida: no cambia ningun resultado.
printf('==================== JUSTIFICACION ============================\n');
kj = 0;
kj++; printf(' %d) Configuracion: %s  (%s).\n', kj, txtc.(CONFIG), q0);
if isempty(MANOMETROS)
  Ij = instalacion(0, P);
  kj++; printf(' %d) Curva de la INSTALACION: energia entre 1 y 2 con perdidas:\n', kj);
  printf('    Hm(Q) = (z2 + p2/gam) - (z1 + p1/gam%s) + dS(Q) + dI(Q)%s + salida\n', ...
         ifelse_str(strcmp(ORIGEN,'manometro'), ' + vs^2/2g', ''), ifelse_str(N_RAMAS > 1, ' + dR(Q)', ''));
  printf('    Hest = %.2f m (a Q = 0); las perdidas crecen ~Q^2 (Darcy-Colebrook, f se recalcula con Re).\n', Ij.Hest);
  printf('    Punto 1 = %s; punto 2 = %s.\n', ifelse_str(strcmp(ORIGEN,'tanque'), ...
         'superficie del tanque (v1 = 0)', 'manometro en la succion (v1 = vs)'), ...
         ifelse_str(strcmp(DESCARGA,'tanque'), sprintf('tanque de llegada (+K_SAL v^2/2g, K_SAL = %g)', K_SAL), ...
                    'chorro libre por la tobera (+vt^2/2g)'));
  kj++;
  switch CONFIG
    case 'sola'
      printf(' %d) Curva de la bomba: H(Q) de la tabla, interpolada.\n', kj);
    case 'serie'
      printf(' %d) Serie: el MISMO Q pasa por todas -> H_conjunto(Q) = suma de las H(Q) de cada bomba.\n', kj);
    case 'paralelo'
      printf(' %d) Paralelo: todas dan la MISMA H -> Q_conjunto(H) = suma de los Q(H) de cada bomba%s.\n', kj, ...
             ifelse_str(SUCC_INDIV, ' (cada una descuenta su propia perdida de succion)', ''));
  end
  if R.ok
    kj++; printf(' %d) Punto de funcionamiento = corte H_conjunto(Q) = Hm(Q):\n', kj);
    printf('    Q = %.3f L/s, H = %.2f m  (Hest %.2f + perdidas %.2f).\n', R.Q*1000, R.H, R.I.Hest, R.I.Hm - R.I.Hest);
    if nb > 1
      printf('    Por bomba: %s\n', strjoin(arrayfun(@(k) sprintf('B%d Q = %.3f L/s, H = %.2f m', k, R.Qk(k)*1000, R.Hk(k)), ...
             1:nb, 'UniformOutput', false), ';  '));
    end
  else
    kj++; printf(' %d) No hay corte: %s\n', kj, R.aviso);
  end
else
  kj++; printf(' %d) MANOMETROS: H de la bomba medida directo, H = (pB - pA)/gam%s;\n', kj, ...
               ifelse_str(numel(D_MAN) == 2, ' + (vB^2 - vA^2)/2g', ''));
  printf('    con esa H se entra a la curva H(Q) y sale Q = %.3f L/s (no hace falta la instalacion).\n', R.Q*1000);
end
if R.ok
  kj++; printf(' %d) Potencia: P = gam Q H / eta de cada bomba con SU Q y SU H; eta de su curva.\n', kj);
  printf('    P total = %.2f kW (suma de las bombas, vale en serie y en paralelo).\n', sum(R.Pk)/1000);
  if isempty(MANOMETROS)
    kj++; printf(' %d) Cavitacion: NPSHd = (patm-pv)/gam + HA - zB = %.2f + (%.3f) - %.2f',  kj, HATM_PV, R.I.HA, zB);
  else
    kj++; printf(' %d) Cavitacion: NPSHd = (patm-pv)/gam + pA/gam + vA^2/2g (manometro A a la cota del eje)%s', kj, ...
                 ifelse_str(isempty(D_MAN), ', vA con Ds', ''));
  end
  if strcmp(CONFIG, 'serie')
    printf(' (bomba 1; las siguientes suman la H de las anteriores)\n');
  elseif strcmp(CONFIG, 'paralelo')
    printf(' (succion %s)\n', ifelse_str(SUCC_INDIV, 'propia de cada bomba', 'comun con el Q TOTAL'));
  else
    printf('\n');
  end
  printf('    NPSHr de la curva al Q de cada bomba. Cavita si NPSHd < NPSHr: %s.\n', ...
         ifelse_str(any(R.NPSHd < R.NPSHr), 'SI CAVITA alguna', 'ninguna cavita'));
end
if ~isempty(MAN_IMP)
  kj++; printf(' %d) Manometro en la impulsion: HA + H_bomba(Q) = z + p/gam + vi^2/2g -> Q = %.3f L/s;\n', kj, Q_man*1000);
  printf('    con ese Q se ajusta %s para que la instalacion pase por el mismo punto.\n', INCOGNITA);
end
if ~isempty(V_MAX)
  kj++; printf(' %d) V_MAX: Q_max = V_MAX A = %.2f*%.4e = %.3f L/s en la caneria de salida.\n', kj, V_MAX, A_sal, V_MAX*A_sal*1000);
end
if hay_obj
  kj++; printf(' %d) Q objetivo %.3f L/s: la bomba da H = %.2f m y la instalacion pide Hm = %.2f m;\n', ...
               kj, Q_OBJETIVO*1000, Hreq, I0.Hm);
  printf('    la diferencia %.3f m se absorbe con %s = %.3f', Hreq - I0.Hm, INCOGNITA, val_obj);
  switch INCOGNITA
    case 'kv', printf(' (kv extra = diferencia/(vi^2/2g), vi = %.3f m/s)\n', I0.vi);
    case {'z2','z1'}, printf(' m (la diferencia es directamente desnivel)\n');
    otherwise, printf(' kPa (diferencia x gam)\n');
  end
end
if ~isempty(LIMITE_CAV)
  kj++; printf(' %d) Limite de cavitacion: se mueve %s hasta NPSHd = NPSHr (Q %s).\n', kj, LIMITE_CAV, ...
               ifelse_str(LIM_Q_FIJO, 'fijo', 'recalculado en cada paso'));
end
if ~isempty(Q_EVAL) && isempty(MANOMETROS)
  kj++; printf(' %d) Q_EVAL = %.3f L/s: perdidas y NPSH evaluados en ese caudal, fuera del punto de funcionamiento.\n', kj, Q_EVAL*1000);
end
if numel(T_AGUA) > 1
  kj++; printf(' %d) Temperatura: solo cambia (patm - pv)/gam -> NPSHd se corre lo mismo que ese termino.\n', kj);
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
    text(R2.Q*1000, R2.H, sprintf('  Q obj = %.2f L/s\n  H = %.2f m', R2.Q*1000, R2.H), ...
         'fontsize', 8, 'verticalalignment', 'bottom');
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
    text(R.Qk(k)*1000, R.etak(k), sprintf('  %.1f %%', R.etak(k)), 'fontsize', 8, ...
         'verticalalignment', ifelse_str(hay_obj && R2.ok, 'top', 'middle'));
  end
end
if hay_obj && R2.ok
  plot(R2.Qk*1000, R2.etak, 'kd', 'markerfacecolor', 'w', 'markersize', 7);
  for k = 1:nb
    text(R2.Qk(k)*1000, R2.etak(k), sprintf('  %.1f %% (Q obj)', R2.etak(k)), ...
         'fontsize', 8, 'verticalalignment', 'bottom');
  end
end
xlabel('Q por bomba (L/s)'); ylabel('\eta (%)'); title('Rendimiento');

% --- NPSH-Q ---
subplot(2, 2, 4); hold on; grid on;
for k = 1:nbg
  qk = linspace(min(B{k}.Q), max(B{k}.Q), 100);
  plot(qk*1000, NPSHrb(B{k}, qk), '-', 'color', rojo, 'linewidth', 1.5);
end
Q_CAV = [];  TXT_CAV = {};   % cruces NPSHd = NPSHr (bomba 1) -> se marcan y se imprimen
% en paralelo (bombas iguales) cada bomba lleva q y la succion comun Q = nb*q;
% con bombas distintas el reparto depende de H y no hay una sola curva por bomba
hay_curva_nd = isempty(MANOMETROS) && (~strcmp(CONFIG, 'paralelo') || iguales);
if strcmp(CONFIG, 'paralelo'), mQ = nb; else, mQ = 1; end
if hay_curva_nd
  qn = linspace(min(B{1}.Q), max(B{1}.Q), 200);
  qn(qn <= 0) = 1e-7;
  % curva de NPSHd de la instalacion dada; si la incognita mueve la succion
  % (z1 o p1), tambien la de la instalacion corregida (punteada)
  casos_n = {P};  estilo_n = {'-'};  nombre_n = {''};
  if hay_obj && R2.ok && any(strcmp(INCOGNITA, {'z1', 'p1'}))
    casos_n{end+1} = P2;  estilo_n{end+1} = '--';
    nombre_n{end+1} = sprintf(' (con %s = %.2f)', INCOGNITA, val_obj);
  end
  for j = 1:numel(casos_n)
    Pn  = casos_n{j};
    fnd = @(q) Pn.HATM_PV + instalacion(mQ*q, Pn).HA - Pn.zB - dS_bomba(B{1}, q);
    nd  = arrayfun(fnd, qn);
    plot(qn*1000, nd, estilo_n{j}, 'color', verde, 'linewidth', 1.5);
    % cruce: donde NPSHd - NPSHr cambia de signo, refinado con fzero
    dif = nd - NPSHrb(B{1}, qn);
    ic  = find(sign(dif(1:end-1)) ~= sign(dif(2:end)));
    for i = ic
      qx = fzero(@(q) fnd(q) - NPSHrb(B{1}, q), [qn(i) qn(i+1)]);
      if any(abs(Q_CAV - qx) < 1e-6), continue; end      % mismo cruce en dos tramos
      nx = NPSHrb(B{1}, qx);
      if dif(i) > 0, lado = 'Q MAX sin cavitar'; else, lado = 'Q MIN sin cavitar'; end
      Q_CAV(end+1) = qx;
      TXT_CAV{end+1} = sprintf('%s%s: Q = %.3f L/s, NPSHd = NPSHr = %.3f m', ...
                               lado, nombre_n{j}, qx*1000, nx);
      plot([qx qx]*1000, [0 nx], ':', 'color', 'k', 'linewidth', 1);
      plot(qx*1000, nx, 'kp', 'markerfacecolor', 'y', 'markersize', 11);
      text(qx*1000, nx, {['  ' lado], sprintf('  Q = %.2f L/s', qx*1000), ...
                         sprintf('  NPSH = %.2f m', nx)}, ...
           'fontsize', 8, 'verticalalignment', 'top');
    end
  end
end
if R.ok
  plot(R.Qk*1000, R.NPSHr, 'o', 'color', rojo, 'markerfacecolor', rojo);
  plot(R.Qk*1000, R.NPSHd, 's', 'color', verde, 'markerfacecolor', verde);
end
% valores en el punto que se reporta (el del Q objetivo si lo hay)
if hay_obj && R2.ok, Rn = R2; elseif R.ok, Rn = R; else, Rn = []; end
if ~isempty(Rn)
  if hay_obj && R2.ok
    plot(Rn.Qk*1000, Rn.NPSHr, 'o', 'color', rojo, 'markerfacecolor', 'w', 'markersize', 7);
    plot(Rn.Qk*1000, Rn.NPSHd, 's', 'color', verde, 'markerfacecolor', 'w', 'markersize', 7);
  end
  for k = 1:nb
    % la etiqueta del valor mayor va arriba y la del menor abajo (no se pisan)
    if Rn.NPSHd(k) >= Rn.NPSHr(k), vd = 'bottom'; vr = 'top'; else, vd = 'top'; vr = 'bottom'; end
    text(Rn.Qk(k)*1000, Rn.NPSHr(k), sprintf('NPSHr = %.2f  ', Rn.NPSHr(k)), ...
         'fontsize', 8, 'horizontalalignment', 'right', 'verticalalignment', vr, 'color', rojo);
    text(Rn.Qk(k)*1000, Rn.NPSHd(k), sprintf('NPSHd = %.2f  ', Rn.NPSHd(k)), ...
         'fontsize', 8, 'horizontalalignment', 'right', 'verticalalignment', vd, 'color', verde);
  end
end
xlabel('Q por bomba (L/s)'); ylabel('NPSH (m)');
title('NPSH: requerido (rojo) vs disponible (verde)');
yl = ylim; ylim([0 yl(2)]);
if ~isempty(TXT_CAV)
  printf('---------------------------------------------------------------\n');
  printf(' CRUCE NPSHd = NPSHr (marcado con estrella en el grafico NPSH-Q, bomba 1):\n');
  for i = 1:numel(TXT_CAV), printf('   %s\n', TXT_CAV{i}); end
  printf('===============================================================\n');
elseif hay_curva_nd
  printf(' NPSHd y NPSHr no se cruzan dentro de la tabla de la bomba (%.1f a %.1f L/s).\n', ...
         min(B{1}.Q)*1000, max(B{1}.Q)*1000);
end

if ~isempty(GUARDAR_PNG), print(GUARDAR_PNG, '-dpng', '-r150'); end

% Figura de ecuaciones para instalaciones con succion comun.
% Se mantiene el grafico de curvas como figura independiente.
if isempty(MANOMETROS) && isempty(MAN_IMP) && ~SUCC_INDIV
  puntos_ec = {R};
  parametros_ec = {P};
  titulos_ec = {'Punto de funcionamiento'};
  if hay_obj && R2.ok
    puntos_ec{end+1} = R2;
    parametros_ec{end+1} = P2;
    titulos_ec{end+1} = sprintf('Caudal objetivo: %s = %.3f', INCOGNITA, val_obj);
  end
  for j_ec = 1:numel(puntos_ec)
    re = puntos_ec{j_ec};
    pe = parametros_ec{j_ec};
    if ~re.ok, continue; end
    ie = re.I;
    figure('name', ['Ecuaciones de perdidas - ' titulos_ec{j_ec}], ...
           'numbertitle', 'off', 'color', 'white', 'position', [100 80 1000 780]);
    axes('position', [0.04 0.04 0.92 0.92]);
    axis([0 1 0 1]); axis off;
    text(0.02, 0.96, 'ECUACIONES DE LA INSTALACION', 'fontsize', 17, 'fontweight', 'bold');
    text(0.02, 0.91, titulos_ec{j_ec}, 'fontsize', 11);
    if strcmp(pe.ORIGEN, 'tanque') && strcmp(pe.DESCARGA, 'tanque') && pe.N_RAMAS == 1 && pe.K_SAL == 0 && pe.kv == 0 && pe.p1 == 0
      text(0.03, 0.84, 'H_m = H_{Ti} + \DeltaH_i - (H_{Ts} - \DeltaH_s)', 'fontsize', 17);
      text(0.03, 0.77, 'H_{Ti} = z_2 + p_2/(\rhog)          H_{Ts} = z_1', 'fontsize', 15);
      text(0.03, 0.68, '\DeltaH_s = (k_s + f_s L_s/D_s)', 'fontsize', 17);
      text(0.48, 0.68, '\cdot', 'fontsize', 17);
      text(0.57, 0.71, 'Q^2', 'fontsize', 15);
      line([0.55 0.68], [0.68 0.68], 'color', 'k');
      text(0.55, 0.64, '2g A_s^2', 'fontsize', 14);
      text(0.03, 0.56, '\DeltaH_i = (k_i + f_i L_i/D_i)', 'fontsize', 17);
      text(0.48, 0.56, '\cdot', 'fontsize', 17);
      text(0.57, 0.59, 'Q^2', 'fontsize', 15);
      line([0.55 0.68], [0.56 0.56], 'color', 'k');
      text(0.55, 0.52, '2g A_i^2', 'fontsize', 14);
      text(0.03, 0.46, 'TERMINOS DE LA ECUACION', 'fontsize', 12, 'fontweight', 'bold');
      text(0.03, 0.41, sprintf('H_{Ts}: carga en tanque de succion = z1 = %.2f m (superficie libre).', pe.z1), 'fontsize', 10);
      text(0.03, 0.36, sprintf('H_{Ti}: carga en tanque de impulsion = z2 + p2/(rho*g) = %.3f m.', pe.z2 + pe.p2*1000/(pe.rho*pe.g)), 'fontsize', 10);
      text(0.03, 0.31, sprintf('Succion: Ls = %g m; Ds = %g m; ks = %g; fs = %.5f.', pe.Ls, pe.Ds, pe.ks, ie.fs), 'fontsize', 10);
      text(0.03, 0.26, sprintf('Impulsion: Li = %g m; Di = %g m; ki = %g; fi = %.5f.', pe.Li, pe.Di, pe.ki, ie.fi), 'fontsize', 10);
      text(0.03, 0.21, sprintf('As = pi Ds^2/4 = %.5f m2; Ai = pi Di^2/4 = %.5f m2.', pi*pe.Ds^2/4, pi*pe.Di^2/4), 'fontsize', 10);
      text(0.03, 0.16, sprintf('Para Q = %.5f m3/s: perdida succion = %.3f m; impulsion = %.3f m.', re.Q, ie.dS, ie.dI), 'fontsize', 10);
      text(0.03, 0.11, sprintf('Hm = %.3f m.  fs y fi se recalculan para cada Q con Colebrook.', ie.Hm), 'fontsize', 10);
      text(0.03, 0.06, 'Q: caudal; L: largo; D: diametro; k: perdida localizada; f: factor de Darcy.', 'fontsize', 10);
      text(0.03, 0.02, 'p2 en Pa en la formula (en el script se ingresa en kPa); rho: densidad; g: gravedad.', 'fontsize', 10);
    else
    text(0.03, 0.83, 'H_m = H_2 + \DeltaH_i + \DeltaH_r + h_{sal} - (H_1 - \DeltaH_s)', 'fontsize', 17);
    text(0.03, 0.75, 'H_1 = z_1 + p_1/(\rhog) + v_1^2/(2g)       H_2 = z_2 + p_2/(\rhog)', 'fontsize', 15);
    text(0.03, 0.65, '\DeltaH_s = (k_s + f_s L_s/D_s)', 'fontsize', 18);
    text(0.56, 0.68, 'Q^2', 'fontsize', 16);
    line([0.54 0.68], [0.65 0.65], 'color', 'k');
    text(0.54, 0.61, '2g A_s^2', 'fontsize', 15);
    text(0.03, 0.52, '\DeltaH_i = (k_i + k_v + f_i L_i/D_i)', 'fontsize', 18);
    text(0.65, 0.55, 'Q^2', 'fontsize', 16);
    line([0.63 0.77], [0.52 0.52], 'color', 'k');
    text(0.63, 0.48, '2g A_i^2', 'fontsize', 15);
    text(0.03, 0.41, 'A_s = \pi D_s^2/4        A_i = \pi D_i^2/4', 'fontsize', 14);
    text(0.03, 0.34, sprintf('Succion: Ls = %.3g m, Ds = %.3g m, ks = %.3g, fs = %.5f', pe.Ls, pe.Ds, pe.ks, ie.fs), 'fontsize', 11);
    text(0.03, 0.29, sprintf('Impulsion: Li = %.3g m, Di = %.3g m, ki = %.3g, kv = %.3g, fi = %.5f', pe.Li, pe.Di, pe.ki, pe.kv, ie.fi), 'fontsize', 11);
    text(0.03, 0.24, sprintf('Q = %.5f m3/s; perdida en succion = %.3f m; impulsion = %.3f m', re.Q, ie.dS, ie.dI), 'fontsize', 11);
    text(0.03, 0.19, sprintf('Ramas = %.3f m; salida o chorro = %.3f m; carga de bomba = %.3f m', ie.dR, ie.hsal, ie.Hm), 'fontsize', 11);
    text(0.03, 0.12, 'fs y fi son factores de Darcy y se recalculan para cada caudal.', 'fontsize', 10);
    text(0.03, 0.07, 'Presiones en las ecuaciones: Pa; las entradas p1 y p2 se cargan en kPa.', 'fontsize', 10);
    end
  end
end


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

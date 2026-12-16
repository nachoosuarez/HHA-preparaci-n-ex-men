% =========================================================================
%  Alcantarilla.m   -   ALCANTARILLA A TUBO LLENO, TIPO 1 / TIPO 2
%  (Teorico HHA 3.2.1: balance de carga entrada-salida con CD1 + Manning)
% =========================================================================
%
%  CUANDO USAR
%    Alcantarilla (uno o varios tubos / celdas iguales en paralelo) que
%    funciona LLENA:
%      TIPO 1  salida ahogada  (h4/D >= 1):  h1 = h4 + perdidas
%      TIPO 2  salida libre pero tubo lleno (hidraulicamente larga):
%              h1 = D + perdidas   (h3 = D), con la entrada ahogada y1/D >= 1.5
%
%  COMO DETECTA EL CASO (cargas lo que da la letra, lo que falta va en [])
%    Q cargado,  Y1 = [] ...... te dan el caudal -> tirante aguas arriba y1
%    Q = [],     Y1 cargado ... te dan y1 (evento extremo) -> caudal Q
%    D cargado ................ tubo CIRCULAR
%    D = [] ................... celda RECTANGULAR B_alc x H_alc
%    H4 cargado ............... h4 es dato (nivel de un lago, o el tirante que
%                               te dio el perfil FGV del cauce, ver FGV.m)
%    H4 = [] .................. h4 = yn del canal de aguas abajo (canal "largo",
%                               sin control). Trapezoidal; m_can = 0 -> rectangular.
%
%  QUE TE DA (lo que suelen pedir)
%    - tipo de flujo (1 o 2) con el chequeo que lo justifica
%    - h1 (sobre zampeado de SALIDA) e y1 = h1 - z (sobre zampeado de ENTRADA)
%    - perdida de entrada y por friccion, por separado
%    - con Y1 dato: el caudal Q que pasa (evento extremo vs caudal de diseno)
%    - yn, yc y clase M/S del canal de aguas abajo (si H4 = [])
%    - grafico: esquema longitudinal + curva h1(Q) de la alcantarilla
%
%  NO USAR / NO CUBRE
%    - Tipos 3 a 6 (entrada NO ahogada, o alcantarilla hidraulicamente CORTA):
%      el script avisa si y1/D < 1.5, pero no los resuelve.
%    - Tipo 2 vs Tipo 3 (larga vs corta) se decide con el abaco del teorico
%      (Fig. 3.2.5 / 3.2.6, con L/D y S0). Aca se ASUME larga -> Tipo 2.
%    - colector a superficie libre (no lleno) -> FGV.m con D cargado
%
%  COMO CORRER
%    Octave: abrir este archivo y F5 (o escribir  Alcantarilla  en la consola
%    parado en esta carpeta). Editar SOLO el bloque EDITAR ACA.
%
%  Formula (Q por tubo = Q/Ntubos, AT y Rh a seccion llena):
%    h1 - h_sal = Qt^2 * [ 1/(2 g CD1^2 AT^2)  +  n^2 L /(AT^2 Rh^(4/3)) ]
%    h_sal = h4 (Tipo 1) o D (Tipo 2)  ->  h_sal = max(h4, D)
%    CD1 de la Tabla 3.2.1 interpolado en r/D.   z = S0_alc * L.
% =========================================================================
1;
clear; clc; close all;

%% ============================ EDITAR ACA ================================
% --- dato de la letra: UNO de los dos, el otro en [] ---
Q  = [10 6];            % caudal(es) TOTAL(es) en m3/s (uno o varios)   -> calcula y1
Y1 = [];                % tirante(s) aguas arriba sobre zampeado de ENTRADA (m) -> calcula Q

% --- alcantarilla ---
D       = 1.0;          % diametro (m).  [] -> celda rectangular B_alc x H_alc
B_alc   = [];           % ancho (m)                          (solo si D = [])
H_alc   = [];           % altura (m), hace de "D"            (solo si D = [])
Ntubos  = 3;            % tubos / celdas iguales en paralelo (Q se reparte igual)
n_alc   = 0.013;        % Manning de la alcantarilla
L_alc   = 15;           % largo (m)
S0_alc  = 0.0007;       % pendiente de la alcantarilla -> z = S0_alc*L (desnivel entrada-salida)
rD      = 0.02;         % r/D (o r/H) de la embocadura -> CD1 de la Tabla 3.2.1

% --- tirante a la salida h4 ---
H4      = [];           % h4 (m) dato, uno por caso (o uno para todos). [] -> yn del canal
b_can   = 4.5;          % ancho de fondo del canal de aguas abajo (m)    (si H4 = [])
m_can   = 2.5;          % talud m:1 (m = 0 -> rectangular)
n_can   = 0.02;         % Manning del canal
S0_can  = 0.0007;       % pendiente del canal

g = 9.8;                % gravedad (ojo: algunas soluciones oficiales usan 9.81)
GUARDAR_PNG = '';       % ej. 'alcantarilla.png'; '' = no guardar
%% ========================================================================


%% ============================ DETECTOR ==================================
if ~isempty(Q) && ~isempty(Y1), error('Cargaste Q e Y1: deja UNO solo (el otro en []).'); end
if  isempty(Q) &&  isempty(Y1), error('Carga Q (calcula y1) o Y1 (calcula Q).'); end
if ~isempty(Q)
  MODO = 'Q';   Q_DATO = Q;  Y1_DATO = [];
  c1 = 'te dan Q -> calcula y1';                     p1 = 'Q cargado';
else
  MODO = 'y1';  Q_DATO = []; Y1_DATO = Y1;
  c1 = 'te dan y1 -> calcula Q';                     p1 = 'Y1 cargado';
end
if ~isempty(D)
  SECCION = 'circular';     c2 = 'tubo CIRCULAR';   p2 = 'D cargado';
else
  if isempty(B_alc) || isempty(H_alc), error('D = []: carga B_alc y H_alc (celda rectangular).'); end
  SECCION = 'rectangular';  c2 = 'celda RECTANGULAR'; p2 = 'D = []';
end
if ~isempty(H4)
  H4_DESDE = 'dato';  H4_DATO = H4;  c3 = 'h4 DATO';                  p3 = 'H4 cargado';
else
  H4_DESDE = 'canal'; H4_DATO = [];  c3 = 'h4 = yn del canal aguas abajo'; p3 = 'H4 = []';
end
printf('\nCASO DETECTADO: ALCANTARILLA llena, %s, %s, %s\n   (porque %s, %s, %s)\n', ...
       c2, c1, c3, p1, p2, p3);


% ------------------------------ funciones --------------------------------
function [A,B,P,R] = geo_can(y,b,m)
  % canal trapezoidal (m = 0 -> rectangular)
  A = (b + m*y).*y;  B = b + 2*m*y;  P = b + 2*y*sqrt(1 + m^2);  R = A./P;
end
function y = yn_can(Q,b,m,n,S0)
  % tirante normal por Manning
  f  = @(y) Q - (1/n)*geo_can(y,b,m).*(geo_can(y,b,m)./(b + 2*y*sqrt(1+m^2))).^(2/3)*sqrt(S0);
  hi = 1;  while f(hi) > 0, hi = 2*hi; end
  y  = fzero(f, [1e-6 hi]);
end
function y = yc_can(Q,b,m,g)
  % tirante critico: Q^2 B / (g A^3) = 1
  f  = @(y) Q^2*(b + 2*m*y) - g*((b + m*y).*y).^3;
  hi = 1;  while f(hi) > 0, hi = 2*hi; end
  y  = fzero(f, [1e-6 hi]);
end
function h4 = h4_de(Q, k, DESDE, H4, b,m,n,S0)
  % tirante a la salida para el caso k
  if strcmp(DESDE, 'canal')
    h4 = yn_can(Q,b,m,n,S0);
  else
    h4 = H4(min(k, numel(H4)));
  end
end
function s = ifelse_str(c,a,b)
  if c, s = a; else s = b; end
end


% ------------------------------- CALCULO ---------------------------------
if strcmp(SECCION, 'circular')
  Dref = D;  AT = pi*D^2/4;  Pm = pi*D;
  txt_sec = sprintf('circular D = %.3f m', D);
else
  % perimetro CERRADO (conducto lleno): 2(B+H). Ojo: algunas resoluciones viejas
  % usaron 2H+B (perimetro de canal abierto) -> Rh mas grande y h1 algo menor.
  Dref = H_alc;  AT = B_alc*H_alc;  Pm = 2*(B_alc + H_alc);
  txt_sec = sprintf('rectangular %.2f x %.2f m (B x H)', B_alc, H_alc);
end
Rh  = AT/Pm;
CD1 = interp1([0 .02 .06 .08 .10 .12], [.84 .88 .91 .96 .97 .98], min(rD, 0.12));
z   = S0_alc*L_alc;
Ke  = 1/(2*g*CD1^2*AT^2);              % perdida de entrada  = Ke*Qt^2
Kf  = n_alc^2*L_alc/(AT^2*Rh^(4/3));   % perdida de friccion = Kf*Qt^2
K   = Ke + Kf;

if strcmp(H4_DESDE, 'dato') && isempty(H4_DATO)
  error('H4_DESDE = ''dato'' pero H4_DATO esta vacio');
end

if strcmp(MODO, 'Q')
  ncas = numel(Q_DATO);
else
  if isempty(Y1_DATO), error('MODO = ''y1'' pero Y1_DATO esta vacio'); end
  ncas = numel(Y1_DATO);
end

Qs = zeros(1,ncas); h4s = Qs; h1s = Qs; y1s = Qs; tip = Qs; yns = NaN(1,ncas); ycs = yns;
for k = 1:ncas
  if strcmp(MODO, 'Q')
    Qk = Q_DATO(k);
  else
    h1obj = Y1_DATO(k) + z;
    % h1(Q) = max(h4(Q), D) + K (Q/N)^2 es continua y creciente en Q
    fQ = @(Q) max(h4_de(Q,k,H4_DESDE,H4_DATO,b_can,m_can,n_can,S0_can), Dref) ...
              + K*(Q/Ntubos)^2 - h1obj;
    if fQ(1e-6) >= 0          % ni con Q -> 0 se llena el tubo: caso no cubierto
      Qs(k) = NaN;  h4s(k) = NaN;  h1s(k) = h1obj;  y1s(k) = Y1_DATO(k);  tip(k) = 0;
      continue;
    end
    hi = 1;  while fQ(hi) < 0, hi = 2*hi; end
    Qk = fzero(fQ, [1e-6 hi]);
  end
  h4 = h4_de(Qk,k,H4_DESDE,H4_DATO,b_can,m_can,n_can,S0_can);
  if strcmp(H4_DESDE, 'canal')
    yns(k) = h4;  ycs(k) = yc_can(Qk,b_can,m_can,g);
  end
  Qs(k)  = Qk;  h4s(k) = h4;
  tip(k) = ifelse_str(h4/Dref >= 1, 1, 2);
  h1s(k) = max(h4, Dref) + K*(Qk/Ntubos)^2;
  y1s(k) = h1s(k) - z;
end


%% ========================== RESULTADOS A ENTREGAR ========================
printf('\n==================== RESULTADOS A ENTREGAR ====================\n');
printf(' Alcantarilla: %d x %s   n=%.4f  L=%.1f m  S0=%.5f\n', Ntubos, txt_sec, n_alc, L_alc, S0_alc);
printf('   AT = %.4f m2 (c/u)   Rh = %.4f m   CD1(r/D=%.2f) = %.3f   z = S0 L = %.4f m\n', ...
       AT, Rh, rD, CD1, z);
printf('   perdidas = Qt^2 x (%.4f entrada + %.4f friccion),  Qt = Q/%d\n', Ke, Kf, Ntubos);
if strcmp(H4_DESDE, 'canal')
  printf('   h4 = yn del canal: b=%.2f m=%.2f n=%.4f S0=%.5f\n', b_can, m_can, n_can, S0_can);
else
  printf('   h4 = dato (lago o perfil FGV del cauce)\n');
end
for k = 1:ncas
  Qt = Qs(k)/Ntubos;
  printf('---------------------------------------------------------------\n');
  if tip(k) == 0
    printf(' CASO %d:  y1 = %.3f m (dato)  ->  NO llena el tubo (h1 <= max(h4, D)).\n', k, Y1_DATO(k));
    printf('   *** Entrada no ahogada: Tipo 3 o superior, no cubierto aca. ***\n');
    continue;
  end
  if strcmp(MODO, 'Q')
    printf(' CASO %d:  Q = %.3f m3/s (dato)   Q por tubo = %.4f m3/s\n', k, Qs(k), Qt);
  else
    printf(' CASO %d:  y1 = %.3f m (dato)  ->  Q = %.4f m3/s   (Q por tubo = %.4f)\n', ...
           k, Y1_DATO(k), Qs(k), Qt);
  end
  if strcmp(H4_DESDE, 'canal')
    printf('   canal aguas abajo: yn = %.4f m   yc = %.4f m  -> %s\n', yns(k), ycs(k), ...
           ifelse_str(yns(k) > ycs(k), 'M (subcritico)', 'S (supercritico)'));
    if yns(k) < ycs(k)
      printf('   *** canal S: yn como tirante de salida es dudoso, revisar el control ***\n');
    end
  end
  printf('   h4 = %.4f m   h4/D = %.3f  -> ', h4s(k), h4s(k)/Dref);
  if tip(k) == 1
    printf('>= 1: salida AHOGADA  =>  TIPO 1\n');
    printf('   h1 = h4 + perdidas\n');
  else
    printf('< 1: salida libre  =>  TIPO 2 (si es hidraulicamente larga)\n');
    printf('   h1 = D + perdidas   (h3 = D, sale a tubo lleno)\n');
  end
  printf('   perdida entrada = %.4f m   perdida friccion = %.4f m   V = %.3f m/s\n', ...
         Ke*Qt^2, Kf*Qt^2, Qt/AT);
  printf('   h1 = %.4f m  (sobre zampeado de SALIDA)\n', h1s(k));
  printf('   >> y1 = h1 - z = %.4f m   y1/D = %.3f  (sobre zampeado de ENTRADA)\n', ...
         y1s(k), y1s(k)/Dref);
  if tip(k) == 2
    if y1s(k)/Dref >= 1.5
      printf('   y1/D >= 1.5: entrada ahogada, OK Tipo 2.\n');
      printf('   (larga vs corta: confirmar con el abaco Fig. 3.2.5, L/D = %.1f, S0 = %.4f)\n', ...
             L_alc/Dref, S0_alc);
    else
      printf('   *** y1/D < 1.5: la entrada NO queda ahogada -> NO es Tipo 2.    ***\n');
      printf('   *** Es Tipo 3 o superior: este script no lo resuelve.          ***\n');
    end
  end
end
printf('===============================================================\n\n');


%% ======================= JUSTIFICACION (como se hizo) ====================
% Solo explica con los numeros de esta corrida: no cambia ningun resultado.
printf('==================== JUSTIFICACION ============================\n');
printf(' 1) Seccion del tubo lleno: AT = %.4f m2, P = %.4f m, Rh = AT/P = %.4f m.\n', AT, Pm, Rh);
printf('    %d tubo(s) en paralelo con la misma carga: Q se reparte igual, Qt = Q/%d.\n', Ntubos, Ntubos);
printf(' 2) Entre el remanso de aguas arriba (1) y la salida se conserva la ENERGIA\n');
printf('    con perdidas (Bernoulli): h1 = h_sal + perdida de entrada + perdida por friccion.\n');
printf('    Entrada: Qt = CD1 AT sqrt(2g dh) -> dh_e = Qt^2/(2g CD1^2 AT^2), CD1 = %.3f (r/D = %.2f, Tabla 3.2.1)\n', CD1, rD);
printf('    Friccion (Manning a tubo lleno): Sf = n^2 V^2/Rh^(4/3) -> dh_f = Qt^2 n^2 L/(AT^2 Rh^(4/3))\n');
printf('    -> h1 = h_sal + Qt^2 (%.4f + %.4f) = h_sal + %.4f Qt^2\n', Ke, Kf, K);
if strcmp(H4_DESDE, 'canal')
  printf(' 3) h4: canal largo aguas abajo sin control -> h4 = yn por Manning del canal.\n');
else
  printf(' 3) h4: dato (nivel de lago o tirante del perfil FGV del cauce).\n');
end
printf(' 4) h_sal = max(h4, D): si h4 >= D la salida esta ahogada (TIPO 1, h_sal = h4);\n');
printf('    si h4 < D sale a tubo lleno con h3 = D (TIPO 2, alcantarilla larga).\n');
printf(' 5) y1 = h1 - z, con z = S0 L = %.5f*%.1f = %.4f m (h1 se mide desde el zampeado de salida).\n', ...
       S0_alc, L_alc, z);
for k = 1:ncas
  if tip(k) == 0
    printf('    Caso %d: y1 = %.3f m no alcanza a llenar el tubo -> fuera del alcance (Tipo 3+).\n', k, Y1_DATO(k));
    continue;
  end
  Qt = Qs(k)/Ntubos;  hs = max(h4s(k), Dref);
  if strcmp(MODO, 'Q')
    printf('    Caso %d (Q = %.3f dato): h4 = %.4f -> TIPO %d, h_sal = %.4f;\n', k, Qs(k), h4s(k), tip(k), hs);
    printf('      h1 = %.4f + %.4f*%.4f^2 = %.4f m;  y1 = %.4f - %.4f = %.4f m.\n', ...
           hs, K, Qt, h1s(k), h1s(k), z, y1s(k));
  else
    printf('    Caso %d (y1 = %.3f dato): h1 = y1 + z = %.4f m. Se tantea Q hasta cumplir\n', k, Y1_DATO(k), h1s(k));
    printf('      h1 = max(h4(Q), D) + %.4f (Q/%d)^2 -> Q = %.4f m3/s (h4 = %.4f, TIPO %d).\n', ...
           K, Ntubos, Qs(k), h4s(k), tip(k));
  end
  if tip(k) == 2
    printf('      Chequeo Tipo 2: y1/D = %.3f %s 1.5 -> entrada %s.\n', y1s(k)/Dref, ...
           ifelse_str(y1s(k)/Dref >= 1.5, '>=', '<'), ifelse_str(y1s(k)/Dref >= 1.5, 'ahogada, OK', 'NO ahogada, no vale Tipo 2'));
  end
end
printf('===============================================================\n\n');


%% =============================== GRAFICO ================================
azul = [0 0.30 0.75];  rojo = [0.85 0 0];  verde = [0 0.55 0];  gris = [0.4 0.4 0.4];
col  = {azul, rojo, verde, [0.6 0 0.6], [0.9 0.5 0]};
figure('name','Alcantarilla');

% (1) esquema longitudinal (x = 0 entrada, x = L salida, cota 0 = zampeado de salida)
subplot(2,1,1); hold on; grid on; box on;
Lv = max(3*Dref, 0.3*L_alc);                     % largo dibujado de canal a cada lado
plot([0 L_alc], [z 0], 'k-', 'linewidth', 2);                 % zampeado del tubo
plot([0 L_alc], [z+Dref Dref], 'k-', 'linewidth', 2);         % clave del tubo
plot([-Lv 0], [z z], 'color', gris, 'linewidth', 1.5);        % fondo aguas arriba
plot([L_alc L_alc+Lv], [0 0], 'color', gris, 'linewidth', 1.5);  % fondo aguas abajo
leg = {};  hl = [];
for k = 1:ncas
  c = col{1 + mod(k-1, numel(col))};
  hk = plot([-Lv 0], [h1s(k) h1s(k)], '-', 'color', c, 'linewidth', 2);
  plot([L_alc L_alc+Lv], [h4s(k) h4s(k)], '-', 'color', c, 'linewidth', 2);
  % piezometrica: cae la perdida de entrada (+ V^2/2g) en x = 0 y despues friccion lineal
  Qt_k = Qs(k)/Ntubos;
  plot([0 0 L_alc], [h1s(k) h1s(k)-Ke*Qt_k^2 max(h4s(k),Dref)], '--', 'color', c);
  text(-Lv, h1s(k), sprintf(' y1=%.2f', y1s(k)), 'color', c, 'verticalalignment', 'bottom');
  text(L_alc+Lv, h4s(k), sprintf('h4=%.2f ', h4s(k)), 'color', c, ...
       'horizontalalignment', 'right', 'verticalalignment', 'bottom');
  hl(end+1) = hk;
  leg{end+1} = ifelse_str(tip(k) == 0, sprintf('y1=%.2f  no llena', y1s(k)), ...
                          sprintf('Q=%.2f  Tipo %d', Qs(k), tip(k)));
end
legend(hl, leg, 'location', 'northeast');
xlabel('x (m)   [0 = entrada, L = salida]');  ylabel('cota (m) sobre zampeado de salida');
title(sprintf('Alcantarilla %d x %s   (- - piezometrica)', Ntubos, txt_sec));
xlim([-Lv L_alc+Lv]);  ylim([min(0, -0.1*Dref) 1.25*max([h1s Dref*1.2])]);

% (2) curva h1(Q) de la alcantarilla
subplot(2,1,2); hold on; grid on; box on;
Qc = linspace(1e-3, 1.4*max(Qs), 120);
for k = 1:ifelse_str(strcmp(H4_DESDE,'canal'), 1, min(ncas, numel(H4_DATO)))
  h1c = zeros(size(Qc));
  for i = 1:numel(Qc)
    h4c = h4_de(Qc(i),k,H4_DESDE,H4_DATO,b_can,m_can,n_can,S0_can);
    h1c(i) = max(h4c, Dref) + K*(Qc(i)/Ntubos)^2;
  end
  plot(Qc, h1c - z, '-', 'color', col{1 + mod(k-1, numel(col))}, 'linewidth', 1.5);
end
plot(Qs, y1s, 'ko', 'markerfacecolor', 'k');
plot(Qc([1 end]), 1.5*Dref*[1 1], ':', 'color', rojo);
if strcmp(SECCION,'circular'), letraD = 'D'; else letraD = 'H'; end
text(Qc(2), 1.5*Dref, [' y1/' letraD ' = 1.5'], 'color', rojo, 'verticalalignment', 'bottom');
xlabel('Q total (m3/s)');  ylabel('y1 (m)');
title('Curva y1(Q): tirante aguas arriba necesario para pasar Q');

if ~isempty(GUARDAR_PNG), print(GUARDAR_PNG, '-dpng', '-r150'); end


%% =========================== CALCULOS SUELTOS ===========================
%  Despues de correr, las funciones y variables quedan cargadas. Ejemplos
%  (copiar a la consola):
%
%    yn_can(8, b_can, m_can, n_can, S0_can)      % yn del canal para otro Q
%    yc_can(8, b_can, m_can, g)                  % yc del canal para otro Q
%    max(1.2, Dref) + K*(8/Ntubos)^2 - z         % y1 para Q = 8 con h4 = 1.2
%    Ntubos*sqrt((2.5 + z - Dref)/K)             % Q Tipo 2 para y1 = 2.5
%    Ntubos*sqrt((2.5 + z - 1.3)/K)              % Q Tipo 1 para y1 = 2.5, h4 = 1.3
%    1/sqrt(1 + 0.29)                            % CD1 desde un kE (CD1 = 1/sqrt(1+kE))

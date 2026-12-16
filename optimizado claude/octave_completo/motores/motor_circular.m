% =========================================================================
%  motor_circular.m  -  MOTOR (no se corre solo: lo llama FGV.m con source)
%  Colector CIRCULAR a superficie libre
%  Codigo copiado TAL CUAL de FGV_circular.m (lineas 56-295) (verificado contra los resueltos).
%  Las variables de entrada las arma FGV.m a partir del bloque EDITAR ACA.
% =========================================================================
1;


% ------------------------------ funciones --------------------------------
function [A,B,P,R,yG,th] = geo(y,d)
  % geometria de la seccion circular para tirante y (0 < y <= d)
  y  = min(max(y, 1e-9), d);
  th = 2*acos(1 - 2*y/d);                 % angulo al centro (rad)
  A  = d^2*(th - sin(th))/8;
  B  = d*sin(th/2);
  P  = th*d/2;
  R  = A./P;
  yG = 4*d*sin(th/2).^3./(6*(th - sin(th))) - d/2*cos(th/2);   % prof. del baricentro
end
function E = Esp(y,Q,d,g)
  A = geo(y,d);  E = y + Q^2./(2*g*A.^2);
end
function M = Mom(y,Q,d,g)
  [A,B,P,R,yG] = geo(y,d);  M = yG.*A + Q^2./(g*A);
end
function F2 = froude2(y,Q,d,g)
  [A,B] = geo(y,d);  F2 = Q^2*B./(g*A.^3);
end
function Sf = Sfric(y,Q,d,n)
  [A,B,P,R] = geo(y,d);  Sf = Q^2*n^2./(A.^2.*R.^(4/3));
end
function Qm = Q_manning(y,d,n,S0)
  [A,B,P,R] = geo(y,d);  Qm = A.*R.^(2/3)*sqrt(S0)/n;
end
function yc = tirante_critico(Q,d,g)
  % Fr -> infinito cuando y -> 0 y Fr -> 0 cuando y -> d: siempre hay yc
  yc = fzero(@(y) froude2(y,Q,d,g) - 1, [1e-6*d, d*(1 - 1e-9)]);
end
function y = alterno(E,Q,d,g,yc,rama)
  % tirante con energia E en la rama 'sub' (y > yc) o 'sup' (y < yc)
  f = @(y) Esp(y,Q,d,g) - E;
  if strcmp(rama,'sub')
    if f(d) < 0, error('Con E = %.4f el alterno subcritico no entra en el tubo (y > d)', E); end
    y = fzero(f, [yc, d]);
  else
    y = fzero(f, [1e-6*d, yc]);
  end
end
function y2 = conjugado(y1,Q,d,g,yc)
  % conjugado del resalto (mismo momento). NaN si el conjugado subcritico no entra (> d)
  M0 = Mom(y1,Q,d,g);  f = @(y) Mom(y,Q,d,g) - M0;
  if f(yc) >= 0, y2 = yc; return; end
  if y1 < yc
    if f(d) < 0, y2 = NaN; return; end
    y2 = fzero(f, [yc, d]);
  else
    y2 = fzero(f, [1e-6*d, yc]);
  end
end
function t = tau(y,S,d)
  % tension rasante media (Pa) con pendiente S (S0 en uniforme, Sf en FGV)
  [A,B,P,R] = geo(y,d);  t = 9800*R.*S;
end
function t = nombre_curva(y,yn,yc)
  if isnan(yn), t = '(sin yn)';
  elseif yn > yc
    if y > yn, t = 'M1'; elseif y > yc, t = 'M2'; else t = 'M3'; end
  else
    if y > yc, t = 'S1'; elseif y > yn, t = 'S2'; else t = 'S3'; end
  end
end
function [v,term,dirn] = eventos(y,yc,d,yobj)
  v = [y - yc; y - d*(1 - 1e-4); y - yobj];  term = [1;1;1];  dirn = [0;0;0];
end
function [x,y,ie] = perfil(y0,x0,x1,Q,d,n,S0,g,yc,yobj)
  % integra dy/dx = (S0 - Sf)/(1 - Fr^2) de x0 a x1.
  % ie = 1 corto en yc, 2 lleno el tubo (entra en carga), 3 llego a yobj, [] llego a x1
  f   = @(x,y) (S0 - Sfric(y,Q,d,n)) ./ (1 - froude2(y,Q,d,g));
  ev  = @(x,y) eventos(y,yc,d,yobj);
  opt = odeset('RelTol',1e-8,'AbsTol',1e-10,'Events',ev,'MaxStep',abs(x1-x0)/200);
  w = warning('off','all');
  [x,y,xe,ye,ie] = ode45(f,[x0 x1],y0,opt);                        % 1a pasada: que evento corta
  xf  = x(end);
  opt = odeset(opt,'MaxStep',max(abs(xf-x0),1e-6)/2000);
  [x,y] = ode45(f,[x0 xf+sign(x1-x0)*1e-9],y0,opt);                % 2a pasada fina
  warning(w);
  if abs(xf-x1) < 1e-6, ie = []; end
  if ~isempty(ie), ie = ie(end); end
end
function s = ifelse_str(c,s1,s2)
  if c, s = s1; else s = s2; end
end
function v = ifelse_val(c,v1,v2)
  if c, v = v1; else v = v2; end
end
% -------------------------------------------------------------------------


%% ============================== CALCULO =================================
[Al,Bl,Pl,Rl] = geo(d,d);
Qll  = Q_manning(d,d,n,S0);                         % caudal a seccion llena
Vll  = Qll/Al;
ymx  = fminbnd(@(y) -Q_manning(y,d,n,S0), 0.85*d, d);
Qnmx = Q_manning(ymx,d,n,S0);                       % maximo en uniforme (~0.938 d)

yc = tirante_critico(Q,d,g);
Ec = Esp(yc,Q,d,g);

yn1 = NaN;  yn2 = NaN;
if Q < Qnmx
  yn1 = fzero(@(y) Q_manning(y,d,n,S0) - Q, [1e-6*d, ymx]);
  if Q > Qll, yn2 = fzero(@(y) Q_manning(y,d,n,S0) - Q, [ymx, d]); end
end
yn = yn1;
if isnan(yn),   tipo = 'SIN uniforme a superficie libre (Q > Q max): en uniforme trabaja EN CARGA';
elseif yn > yc, tipo = 'M (pendiente suave, uniforme subcritico)';
else            tipo = 'S (pendiente fuerte, uniforme supercritico)'; end
esM = isnan(yn) || yn > yc;

% --- perfil -------------------------------------------------------------
if isnan(yn), yobj = NaN; end
switch CONTROL
  case 'caida'
    if esM
      x0 = L;  y0 = yc*(1 + 1e-3);  x1 = 0;  nota = 'caida libre en x = L: y = yc a la salida';
    else
      x0 = 0;  y0 = yc*(1 - 1e-3);  x1 = L;  nota = 'colector S: la caida no controla; y = yc a la ENTRADA';
    end
  case 'tirante'
    x0 = X_CTRL;  y0 = Y_CTRL;
    if Y_CTRL >= d, error('Y_CTRL >= d: el tubo esta en carga en el control, no es FGV.'); end
    if Y_CTRL > yc, x1 = 0; nota = sprintf('tirante %.3f m en x = %.1f (subcritico, se integra hacia aguas arriba)', Y_CTRL, X_CTRL);
    else            x1 = L; nota = sprintf('tirante %.3f m en x = %.1f (supercritico, se integra hacia aguas abajo)', Y_CTRL, X_CTRL); end
  otherwise
    error('CONTROL tiene que ser ''caida'' o ''tirante''');
end
if ~isnan(yn)
  if abs(y0 - yn)/yn <= TOL_YN, yobj = NaN;            % ya arranca en uniforme
  else yobj = yn*(1 + TOL_YN*sign(y0 - yn)); end
end
[xp,yp,ie] = perfil(y0, x0, x1, Q,d,n,S0,g,yc,yobj);
[xp,k] = sort(xp);  yp = yp(k);  xp(abs(xp) < 1e-6) = 0;
curva = nombre_curva(y0,yn,yc);
x_llega_yn = NaN;  x_carga = NaN;  x_yc = NaN;
if isequal(ie,3), x_llega_yn = abs(x0 - ifelse_val(x1 < x0, xp(1), xp(end))); end
if isequal(ie,2), x_carga = ifelse_val(x1 < x0, xp(1), xp(end)); end
if isequal(ie,1) && ~strcmp(CONTROL,'caida'), x_yc = ifelse_val(x1 < x0, xp(1), xp(end)); end


%% ========================== RESULTADOS A ENTREGAR ========================
printf('\n==================== RESULTADOS A ENTREGAR ====================\n');
printf(' Datos: Q=%.4f m3/s  d=%.3f m  S0=%.5f  n=%.4f  g=%.2f  L=%.1f m\n', Q,d,S0,n,g,L);
printf('---------------------------------------------------------------\n');
printf(' Seccion llena:  Q_ll = %.4f m3/s   V_ll = %.3f m/s\n', Qll, Vll);
printf(' Q maximo en uniforme = %.4f m3/s  en y = %.4f m (y/d = %.3f)\n', Qnmx, ymx, ymx/d);
printf(' Q / Q_ll = %.3f\n', Q/Qll);
printf('---------------------------------------------------------------\n');
[A,B,P,R] = geo(yc,d);
printf(' yc = %.4f m  (yc/d = %.3f)   Ec = %.4f m   Vc = %.3f m/s\n', yc, yc/d, Ec, Q/A);
if ~isnan(yn1)
  [A,B,P,R] = geo(yn1,d);
  printf(' yn = %.4f m  (yn/d = %.3f)   V = %.3f m/s   Fr = %.3f   tau = %.2f Pa\n', ...
         yn1, yn1/d, Q/A, sqrt(froude2(yn1,Q,d,g)), tau(yn1,S0,d));
end
if ~isnan(yn2)
  printf(' 2do yn = %.4f m  (y/d = %.3f): Q_ll < Q < Q max -> hay DOS tirantes normales.\n', yn2, yn2/d);
  printf('   El estable / el que se usa es el menor (%.4f); por encima de %.4f\n', yn1, yn2);
  printf('   el tubo tiende a entrar en carga.\n');
end
printf(' Colector tipo %s\n', tipo);
printf('---------------------------------------------------------------\n');
printf(' Perfil: %s\n', nota);
printf(' Curva %s.  y(x=%.1f) = %.4f m  ->  y(x=%.1f) = %.4f m\n', curva, xp(1), yp(1), xp(end), yp(end));
if ~isnan(yn2) && y0 > yn2
  printf(' Ojo: y0 > 2do yn -> Sf > S0, hacia aguas arriba el tirante SUBE hacia d.\n');
end
y_extremo = ifelse_val(x1 < x0, yp(1), yp(end));     % tirante en la punta lejana del perfil
if ~isnan(x_llega_yn)
  printf(' Llega a yn (+-%.0f%%) a %.1f m del control\n', 100*TOL_YN, x_llega_yn);
elseif ~isnan(yn) && isempty(ie) && abs(y_extremo - yn)/yn > TOL_YN
  printf(' En el largo del colector NO llega a yn\n');
end
if ~isnan(x_carga)
  printf(' *** El tirante llega a d en x = %.1f m: el colector ENTRA EN CARGA ahi ***\n', x_carga);
end
if ~isnan(x_yc)
  printf(' *** La curva toca yc en x = %.1f m: hay un RESALTO o un cambio de control\n', x_yc);
  printf('     (buscarlo con conjugado(); ver CALCULOS SUELTOS) ***\n');
end
printf('===============================================================\n\n');


%% ======================= JUSTIFICACION (como se hizo) ====================
% Solo explica con los numeros de esta corrida: no cambia ningun resultado.
printf('==================== JUSTIFICACION ============================\n');
printf(' 1) Geometria circular: A, B, P, Rh en funcion del angulo theta con y = d/2 (1 - cos(theta/2)).\n');
printf('    Seccion llena (Manning, Rh = d/4): Q_ll = %.4f m3/s. Q/Q_ll = %.3f.\n', Qll, Q/Qll);
printf('    El maximo caudal en uniforme NO es a seccion llena: Qmax = %.4f m3/s en y/d = %.3f\n', Qnmx, ymx/d);
printf('    (cerca de la clave P crece mas rapido que A y baja Rh).\n');
[Ac] = geo(yc,d);
printf(' 2) yc: Fr = 1 -> Q^2 B/(g A^3) = 1:  yc = %.4f m, Ec = %.4f + %.4f = %.4f m\n', ...
       yc, yc, Q^2/(2*g*Ac^2), Ec);
if isnan(yn1)
  printf(' 3) yn: Q > Qmax -> no hay uniforme a superficie libre; en uniforme el tubo va EN CARGA.\n');
else
  [An_] = geo(yn1,d);
  printf(' 3) yn: Manning Q = (1/n) A Rh^(2/3) S0^(1/2) con Q = %.4f -> yn = %.4f m (A = %.4f m2)\n', Q, yn1, An_);
  if ~isnan(yn2), printf('    Q_ll < Q < Qmax: hay dos soluciones; se usa la menor (%.4f m).\n', yn1); end
  printf('    yn %s yc -> colector %s\n', ifelse_str(yn > yc, '>', '<='), tipo);
end
printf(' 4) Control: %s.\n', nota);
if strcmp(CONTROL,'caida')
  if esM
    printf('    Colector M (subcritico): la caida libre es seccion de control, y(L) = yc;\n');
    printf('    se integra hacia AGUAS ARRIBA.\n');
  else
    printf('    Colector S (supercritico): el control esta aguas ARRIBA; la entrada pasa por yc\n');
    printf('    y se integra hacia AGUAS ABAJO. La caida del final no influye.\n');
  end
else
  printf('    Y_CTRL %s yc -> rama %s, se integra hacia aguas %s.\n', ifelse_str(Y_CTRL > yc, '>', '<='), ...
         ifelse_str(Y_CTRL > yc, 'subcritica', 'supercritica'), ifelse_str(Y_CTRL > yc, 'arriba', 'abajo'));
end
printf(' 5) FGV: dy/dx = (S0 - Sf)/(1 - Fr^2), Sf por Manning. Curva %s:\n', curva);
printf('    y(x=%.1f) = %.4f m -> y(x=%.1f) = %.4f m.\n', xp(1), yp(1), xp(end), yp(end));
if ~isnan(x_carga), printf('    En x = %.1f m y llega a d: ahi deja de ser superficie libre (en carga).\n', x_carga); end
if ~isnan(x_yc), printf('    En x = %.1f m la curva toca yc: cambio de control / resalto.\n', x_yc); end
printf('===============================================================\n\n');


%% =============================== GRAFICO ================================
azul = [0 0.30 0.75];  rojo = [0.85 0 0];  verde = [0 0.55 0];  gris = [0.4 0.4 0.4];
figure('name','FGV - colector circular');

% (1) perfil longitudinal
subplot(2,1,1); hold on; grid on; box on;
plot([0 L], [d d], 'k-', 'linewidth', 2);                 % clave del tubo
plot([0 L], [0 0], 'k-', 'linewidth', 2);                 % zampeado
plot(xp, yp, '-', 'color', azul, 'linewidth', 2);
plot([0 L], [yc yc], '--', 'color', rojo);
if ~isnan(yn1), plot([0 L], [yn1 yn1], '--', 'color', verde); end
if ~isnan(yn2), plot([0 L], [yn2 yn2], ':', 'color', verde, 'linewidth', 1.5); end
if ~isnan(x_carga), plot(x_carga, d, 'o', 'color', rojo, 'markersize', 8, 'linewidth', 2); end
% ---- cotas de tirantes en los puntos importantes ----
source(fullfile(MOTORES, 'fun_dibujo.m'));
rot_linea(L, yc, sprintf('yc = %.3f', yc), rojo);
if ~isnan(yn1), rot_linea(0.01*L, yn1, sprintf('yn = %.3f', yn1), verde, 'left'); end
rot_linea(0.5*L, d, sprintf('clave d = %.2f', d), [0 0 0], 'center');
x0p = xp(1);  x1p = xp(end);
lab0 = sprintf('y(x=%.0f)', x0p);  lab1 = sprintf('y(x=%.0f)', x1p);
if ~isnan(x_llega_yn)                          % la punta final de la integracion es donde llega a yn
  if x1 < x0, lab0 = sprintf('llega a yn (x=%.0f)', x0p); else lab1 = sprintf('llega a yn (x=%.0f)', x1p); end
end
ld0 = 'der';  ld1 = 'izq';
if ~isnan(x_llega_yn)                          % el resto del colector queda en uniforme: se dibuja y se acota
  if x1 < x0 && x0p > 0
    plot([0 x0p], [yn yn], '-', 'color', azul, 'linewidth', 2);  cota_y(0, 0, yn, 'y(x=0) = yn', azul, 'der');  ld0 = 'izq';
  elseif x1 > x0 && x1p < L
    plot([x1p L], [yn yn], '-', 'color', azul, 'linewidth', 2);  cota_y(L, 0, yn, 'y(x=L) = yn', azul, 'izq');  ld1 = 'der';
  end
end
cota_y(x0p, 0, yp(1),   lab0, azul, ld0);
cota_y(x1p, 0, yp(end), lab1, azul, ld1);
if ~isnan(x_carga), rot_punto(x_carga, d, sprintf('entra en carga x = %.1f', x_carga), rojo); end
if ~isnan(x_yc),    rot_punto(x_yc, yc, sprintf('llega a yc x = %.1f', x_yc), rojo); end
xlim([-0.04*L 1.04*L]);  ylim([0 1.15*d]);
leyenda_cotas();                                % rotulos en tabla al costado
xlabel('x (m)   [entrada x = 0, salida x = L]');  ylabel('tirante y (m)');
title(sprintf('Curva %s   yc=%.3f (rojo)  yn=%.3f (verde)  d=%.2f', curva, yc, yn1, d));

% (2) seccion transversal con yn y yc
subplot(2,2,3); hold on; axis equal; box on;
t = linspace(0, 2*pi, 200);
plot(d/2*cos(t), d/2 + d/2*sin(t), 'k-', 'linewidth', 2);
if ~isnan(yn1)
  [A,B] = geo(yn1,d);  yy = linspace(0, yn1, 80);  [Ay,By] = geo(yy,d);
  fill([-By/2, fliplr(By/2)], [yy, fliplr(yy)], azul, 'facealpha', 0.35, 'edgecolor', 'none');
  plot([-B/2 B/2], [yn1 yn1], '-', 'color', verde, 'linewidth', 2);
end
[A,B] = geo(yc,d);  plot([-B/2 B/2], [yc yc], '--', 'color', rojo, 'linewidth', 2);
xlim([-0.6*d 0.6*d]);  ylim([-0.05*d 1.05*d]);
title('Seccion: yn (verde, agua)  yc (rojo)');

% (3) curva de llenado parcial Q/Qll y V/Vll vs y/d
subplot(2,2,4); hold on; grid on; box on;
yy = linspace(0.01*d, d, 200);
QQ = Q_manning(yy,d,n,S0)/Qll;  [Ay] = geo(yy,d);  VV = (Q_manning(yy,d,n,S0)./Ay)/Vll;
plot(QQ, yy/d, '-', 'color', azul, 'linewidth', 2);
plot(VV, yy/d, '-', 'color', gris, 'linewidth', 1.5);
plot(Q/Qll*[1 1], [0 1], '--', 'color', rojo);
if ~isnan(yn1), plot(Q/Qll, yn1/d, 'o', 'color', verde, 'linewidth', 2); end
if ~isnan(yn2), plot(Q/Qll, yn2/d, 'o', 'color', verde, 'linewidth', 2); end
xlim([0 1.3]);  ylim([0 1]);
xlabel('Q/Q_{ll} (azul)   V/V_{ll} (gris)');  ylabel('y/d');
title('Llenado parcial');
if ~isempty(GUARDAR_PNG), print(GUARDAR_PNG, '-dpng', '-r110'); end


%% ========================== CALCULOS SUELTOS =============================
% Las funciones quedan cargadas despues de correr el script (en la consola):
%   geo(0.6,d)                         [A,B,P,R,yG,th] para y = 0.6
%   Esp(0.6,Q,d,g)                     energia especifica
%   alterno(E,Q,d,g,yc,'sub')          tirante subcritico con energia E
%   conjugado(0.4,Q,d,g,yc)            conjugado del resalto (NaN si no entra en el tubo)
%   Q_manning(0.6,d,n,S0)              caudal en uniforme con tirante 0.6
%   fzero(@(y) Q_manning(y,d,n,S0) - 0.5, [1e-3, 0.93*d])   yn para otro caudal
%   tau(0.6,S0,d)                      tension rasante (Pa)

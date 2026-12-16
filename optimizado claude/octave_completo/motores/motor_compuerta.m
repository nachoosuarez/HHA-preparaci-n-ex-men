% =========================================================================
%  motor_compuerta.m  -  MOTOR (no se corre solo: lo llama FGV.m con source)
%  Canal trapezoidal / rectangular con Q dato y COMPUERTA de fondo
%  Codigo copiado TAL CUAL de FGV_trapezoidal.m (lineas 145-357) + bloque rectangular de FGV_rectangular.m (verificado contra los resueltos).
%  Las variables de entrada las arma FGV.m a partir del bloque EDITAR ACA.
% =========================================================================
1;
source(fullfile(MOTORES, 'fun_trapecio.m'));

% ---- funciones agregadas en octave_completo (Q incognita, a por tirante) ----
function [xsub,ysub,Lfin,yref] = rama_sub_ctrl(Q,b,m,n,S0,g,CONTROL,L,h_lago)
  % rama subcritica que impone el control de aguas abajo (x = 0 compuerta)
  yc = tirante_critico(Q,b,m,g);  yn = tirante_normal(Q,b,m,n,S0);
  esM = ~isinf(yn) && yn > yc;
  switch CONTROL
    case 'yn'
      if esM, xsub = [0; 1e6]; ysub = [yn; yn]; else xsub = []; ysub = []; end
      Lfin = 1e6;
    case 'caida'
      [xsub,ysub] = perfil(yc*(1+1e-3), L, 0, Q,b,m,n,S0,g,yc);  Lfin = L;
    case 'lago'
      [xsub,ysub] = perfil(max(h_lago, yc*(1+1e-3)), L, 0, Q,b,m,n,S0,g,yc);  Lfin = L;
  end
  if ~isempty(xsub), [xsub,k] = sort(xsub); ysub = ysub(k); end
  if ~isempty(xsub) && xsub(1) <= 1e-6, yref = interp1(xsub,ysub,0); else yref = NaN; end
end
function y1 = y1_compuerta(a,Q,b,m,g,yref)
  % tirante aguas arriba de la compuerta (libre: alterno de a; ahogada: flujo dividido)
  yc = tirante_critico(Q,b,m,g);
  libre = a < yc && (isnan(yref) || conjugado(a,Q,b,m,g,yc) >= yref);
  if libre
    y1 = alterno(Esp(a,Q,b,m,g),Q,b,m,g,yc,'sub');
  else
    if isnan(yref), y1 = NaN; return; end
    Am = geo(a,b,m);  M3 = Mom(yref,Q,b,m,g);
    fy = @(y) Mom(y,Q,b,m,g) - Q^2./(g*geo(y,b,m)) + Q^2/(g*Am) - M3;
    y2 = fzero(fy, [1e-6, yref]);
    y1 = alterno(y2 + Q^2/(2*g*Am^2),Q,b,m,g,yc,'sub');
  end
end
function yu = y_arriba(y1,X,Q,b,m,n,S0,g)
  % tirante a X metros aguas arriba de la compuerta (NaN si la curva toca yc antes)
  yc = tirante_critico(Q,b,m,g);
  [xu,yv] = perfil(y1, 0, -X, Q,b,m,n,S0,g,yc);
  if abs(xu(end) + X) > 1e-3, yu = NaN; else yu = yv(end); end
end
function r = res_Q(q,a,X,hLA,b,m,n,S0,g,CONTROL,L,h_lago)
  % E(lago) - H_LAGO_A para un caudal q (lago a X m aguas arriba de la compuerta)
  try
    [~,~,~,yr] = rama_sub_ctrl(q,b,m,n,S0,g,CONTROL,L,h_lago);
    y1 = y1_compuerta(a,q,b,m,g,yr);
    yu = y_arriba(y1,X,q,b,m,n,S0,g);
    if isnan(yu), r = NaN; else r = Esp(yu,q,b,m,g) - hLA; end
  catch
    r = NaN;                                    % q fuera de rango (fzero sin cambio de signo)
  end
end
function r = res_a(a,Q,X,Yobj,yref,b,m,n,S0,g)
  try
    y1 = y1_compuerta(a,Q,b,m,g,yref);
    if isnan(y1), r = NaN; return; end
    yu = y_arriba(y1,X,Q,b,m,n,S0,g);
    r = yu - Yobj;
  catch
    r = NaN;
  end
end

%% ============================== CALCULO =================================
gam = 1000*g;                                   % peso especifico (N/m3)
if ~exist('Y_ARRIBA','var'), Y_ARRIBA = []; end
if ~exist('X_PEDIDO','var'), X_PEDIDO = []; end
Q_incog = isempty(Q);
if Q_incog
  % ---- Q incognita: lago A a L_ARRIBA m aguas arriba de la compuerta ----
  if ischar(a), error('Q incognita: la abertura tiene que ser un numero.'); end
  fQ = @(q) res_Q(q,a,L_ARRIBA,H_LAGO_A,b,m,n,S0,g,CONTROL,L,h_lago);
  qs = H_LAGO_A^1.5*b*logspace(-2.5, 1, 40);   % barrido en Q (m3/s)
  rs = arrayfun(fQ, qs);
  i  = find(~isnan(rs(1:end-1)) & ~isnan(rs(2:end)) & sign(rs(1:end-1)) ~= sign(rs(2:end)), 1);
  if isempty(i), error('Q incognita con compuerta: no encuentro Q con E(lago) = H_LAGO_A (revisar L_ARRIBA).'); end
  Q = fzero(fQ, qs([i i+1]), optimset('TolX',1e-8));
end
yc  = tirante_critico(Q,b,m,g);
yn  = tirante_normal(Q,b,m,n,S0);
if isinf(yn),   tipo = 'H/A (sin flujo uniforme)';
elseif yn > yc, tipo = 'M (pendiente suave, uniforme subcritico)';
else            tipo = 'S (pendiente fuerte, uniforme supercritico)'; end
esM = ~isinf(yn) && yn > yc;

% --- abertura minima por tension rasante (no depende del resto) ---------
a_min = NaN;
if ~isempty(TAU_MAX)
  a_min = fzero(@(y) tau(y,Q,b,m,n,g) - TAU_MAX, [1e-4, 50]);
  if isempty(a) && isempty(Y_ARRIBA), a = a_min; end
end

% --- rama SUBCRITICA que impone el control de aguas abajo ---------------
if ~any(strcmp(CONTROL, {'yn','caida','lago'})), error('CONTROL tiene que ser ''yn'', ''caida'' o ''lago'''); end
[xsub,ysub,Lfin,yref] = rama_sub_ctrl(Q,b,m,n,S0,g,CONTROL,L,h_lago);

% --- abertura para un tirante pedido aguas arriba (Y_ARRIBA = [d y]) ----
a_yobj = NaN;
if ~isempty(Y_ARRIBA)
  Xo = Y_ARRIBA(1);  Yo = Y_ARRIBA(2);
  fa = @(aa) res_a(aa,Q,Xo,Yo,yref,b,m,n,S0,g);
  as = linspace(0.02*yc, 0.999*max([yc yref(~isnan(yref))]), 40);
  rs = arrayfun(fa, as);
  i  = find(~isnan(rs(1:end-1)) & ~isnan(rs(2:end)) & sign(rs(1:end-1)) ~= sign(rs(2:end)), 1);
  if isempty(i), error('Y_ARRIBA: no encuentro abertura que deje y = %.3f m a %.1f m aguas arriba.', Yo, Xo); end
  a_yobj = fzero(fa, as([i i+1]), optimset('TolX',1e-8));
  if isempty(a), a = a_yobj; end
end
if isempty(a), error('Pone una abertura a, o TAU_MAX (a_min), o Y_ARRIBA con A_COMPUERTA = ''y''.'); end

% --- descarga libre o ahogada -------------------------------------------
a_star = NaN;
if a < yc, a_star = conjugado(a,Q,b,m,g,yc); end
libre = (a < yc) && (isnan(yref) || a_star >= yref);

% abertura maxima para descarga libre: conj(a_max) = yref
a_max = NaN;
if ~isnan(yref) && yref > yc
  a_max = fzero(@(y) conjugado(y,Q,b,m,g,yc) - yref, [1e-4, yc*(1-1e-6)]);
end

hay_resalto = false;  xr = NaN;  yr1 = NaN;  yr2 = NaN;
if libre
  % compuerta libre: vena contraida = a ; aguas arriba = alterno de a
  E1 = Esp(a,Q,b,m,g);
  y1 = alterno(E1,Q,b,m,g,yc,'sub');
  y2 = a;
  F  = gam*(Mom(y1,Q,b,m,g) - Mom(a,Q,b,m,g));
  % rama supercritica desde la compuerta
  [xsup,ysup] = perfil(a, 0, Lfin, Q,b,m,n,S0,g,yc);
  % resalto: donde el conjugado de la supercritica iguala a la subcritica
  if ~isempty(xsub)
    ok  = xsup >= xsub(1) & xsup <= xsub(end);
    xs  = xsup(ok);  ys = ysup(ok);
    gfun = zeros(size(xs));
    for i = 1:numel(xs), gfun(i) = conjugado(ys(i),Q,b,m,g,yc) - interp1(xsub,ysub,xs(i)); end
    k = find(gfun <= 0, 1);
    if ~isempty(k) && k > 1
      t   = gfun(k-1)/(gfun(k-1) - gfun(k));
      xr  = xs(k-1) + t*(xs(k) - xs(k-1));
      yr1 = interp1(xsup,ysup,xr);
      yr2 = conjugado(yr1,Q,b,m,g,yc);
      hay_resalto = true;
    end
  end
  if hay_resalto, Pdis = gam*Q*(Esp(yr1,Q,b,m,g) - Esp(yr2,Q,b,m,g)); else Pdis = 0; end
else
  % compuerta AHOGADA (flujo dividido): (2)-(3) momento, (1)-(2) energia
  if isnan(yref), error('Ahogada pero sin tirante de aguas abajo: revisar el CONTROL.'); end
  Am = geo(a,b,m);                            % area de la abertura
  M3 = Mom(yref,Q,b,m,g);
  fy = @(y) Mom(y,Q,b,m,g) - Q^2./(g*geo(y,b,m)) + Q^2/(g*Am) - M3;   % yG*A + Q^2/(g Am) = M3
  y2 = fzero(fy, [1e-6, yref]);
  E1 = y2 + Q^2/(2*g*Am^2);
  y1 = alterno(E1,Q,b,m,g,yc,'sub');
  F  = gam*(Mom(y1,Q,b,m,g) - M3);
  Pdis = gam*Q*(E1 - Esp(yref,Q,b,m,g));      % perdida en la compuerta ahogada
end

% --- aguas arriba de la compuerta ----------------------------------------
if esM
  yobj = yn*(1 + TOL_YN*sign(y1 - yn));
  [xup,yup,ieu] = perfil(y1, 0, -L_ARRIBA, Q,b,m,n,S0,g,yc,yobj);
else
  [xup,yup,ieu] = perfil(y1, 0, -L_ARRIBA, Q,b,m,n,S0,g,yc);
end
x_llega_yn = NaN;  x_res_arriba = NaN;
if esM && isequal(ieu,2), x_llega_yn = -xup(end); end
if esM && abs(y1 - yn)/yn <= TOL_YN, x_llega_yn = 0; end    % ya arranca pegado a yn
if ~esM && ~isinf(yn)          % canal S: la S1 baja hasta yc -> resalto aguas arriba desde yn
  yconj_n = conjugado(yn,Q,b,m,g,yc);
  if yup(end) < yconj_n, x_res_arriba = -interp1(yup,xup,yconj_n); end
end

% --- tirantes pedidos y(x)  (x < 0 aguas arriba, x > 0 aguas abajo) ------
yX = NaN(size(X_PEDIDO));
[xu_s,k] = sort(xup);  yu_s = yup(k);
for i = 1:numel(X_PEDIDO)
  x = X_PEDIDO(i);
  if x <= 0
    if x >= xu_s(1), yX(i) = interp1(xu_s,yu_s,x); end
  elseif libre && (~hay_resalto || x < xr)
    if x <= max(xsup), yX(i) = interp1(xsup,ysup,x); end
  elseif ~isempty(xsub) && x >= xsub(1) && x <= xsub(end)
    yX(i) = interp1(xsub,ysub,x);
  end
end


%% ========================== RESULTADOS A ENTREGAR ========================
printf('\n==================== RESULTADOS A ENTREGAR ====================\n');
printf(' Datos: Q=%.3f m3/s  b=%.3f m  m=%.2f  S0=%.5f  n=%.4f  g=%.2f\n', Q,b,m,S0,n,g);
printf(' Control aguas abajo: %s', CONTROL);
if ~strcmp(CONTROL,'yn'), printf('  (L = %.1f m)', L); end
if strcmp(CONTROL,'lago'), printf('  h_lago = %.3f m', h_lago); end
printf('\n---------------------------------------------------------------\n');
printf(' yc = %.4f m          (Fr = 1)\n', yc);
printf(' yn = %.4f m          (Manning)\n', yn);
printf(' Canal tipo %s\n', tipo);
if Q_incog
  printf('---------------------------------------------------------------\n');
  printf(' Q INCOGNITA: lago A (H = %.3f m) a %.1f m aguas arriba de la compuerta\n', H_LAGO_A, L_ARRIBA);
  printf('   E(y en el lago) = H_LAGO_A  ->  Q = %.4f m3/s\n', Q);
end
printf('---------------------------------------------------------------\n');
printf(' Abertura a = %.4f m', a);
if ~isnan(a_min) && abs(a - a_min) < 1e-9, printf('  (= a_min por rasante)'); end
printf('\n');
if ~isnan(yref), printf(' Tirante subcritico de aguas abajo en la compuerta y_ref = %.4f m\n', yref); end
if ~isnan(a_star), printf(' Conjugado de a:  a* = %.4f m\n', a_star); end
if libre
  printf(' DESCARGA LIBRE   (a < yc y a* >= y_ref)\n');
  printf(' y1 aguas arriba  = %.4f m  (alterno de a, curva %s)\n', y1, nombre_curva(y1,yn,yc));
  printf(' y2 vena contraida = a = %.4f m  (curva %s)\n', a, nombre_curva(a,yn,yc));
  if hay_resalto
    printf(' RESALTO a x = %.2f m aguas abajo de la compuerta:  %.4f -> %.4f m\n', xr, yr1, yr2);
    printf(' Potencia disipada en el resalto Pdis = %.2f kW\n', Pdis/1000);
  else
    printf(' Sin resalto dentro del canal: el flujo sigue supercritico hasta el final.\n');
  end
else
  printf(' DESCARGA AHOGADA  (a >= yc o a* < y_ref)\n');
  printf(' y1 aguas arriba  = %.4f m  (curva %s)\n', y1, nombre_curva(y1,yn,yc));
  printf(' y2 bajo la compuerta (flujo dividido) = %.4f m\n', y2);
  printf(' y3 aguas abajo = y_ref = %.4f m\n', yref);
  printf(' Potencia perdida en la compuerta = %.2f kW\n', Pdis/1000);
end
printf(' FUERZA sobre la compuerta F = %.2f kN\n', F/1000);
if ~isnan(a_max), printf(' Abertura MAXIMA con descarga libre a_max = %.4f m\n', a_max); end
if ~isnan(a_min)
  printf(' Abertura MINIMA por rasante (tau <= %.1f Pa): a_min = %.4f m\n', TAU_MAX, a_min);
end
if ~isnan(a_yobj)
  printf(' Abertura para y = %.3f m a %.1f m aguas arriba: a = %.4f m', Y_ARRIBA(2), Y_ARRIBA(1), a_yobj);
  printf('  (y1 en la compuerta = %.4f m)\n', y1_compuerta(a_yobj,Q,b,m,g,yref));
  printf('   (abrir mas baja el tirante aguas arriba: a >= %.4f para y <= %.3f)\n', a_yobj, Y_ARRIBA(2));
end
printf(' tau en la vena contraida = %.2f Pa\n', tau(a,Q,b,m,n,g));
for i = 1:numel(X_PEDIDO)
  if isnan(yX(i)), printf(' y(x = %.1f m) = fuera del perfil calculado\n', X_PEDIDO(i));
  else printf(' y(x = %.1f m) = %.4f m   (x < 0 aguas arriba)\n', X_PEDIDO(i), yX(i)); end
end
if ~isnan(x_llega_yn)
  printf(' Aguas arriba: la %s llega a yn (+-%.0f%%) a %.0f m de la compuerta\n', ...
         nombre_curva(y1,yn,yc), 100*TOL_YN, x_llega_yn);
elseif esM
  printf(' Aguas arriba: en %.0f m todavia no llega a yn (canal "corto" para la %s)\n', ...
         L_ARRIBA, nombre_curva(y1,yn,yc));
end
if ~isnan(x_res_arriba)
  printf(' Aguas arriba (canal S): resalto a %.1f m antes de la compuerta (yn=%.4f -> %.4f)\n', ...
         x_res_arriba, yn, conjugado(yn,Q,b,m,g,yc));
end
if m == 0                      % rectangular: controles con formulas cerradas
  printf('---------------------------------------------------------------\n');
  printf(' CONTROL CON FORMULAS CERRADAS (rectangular)\n');
  q = Q/b;
  printf('   q = Q/b = %.4f m2/s    yc = (q^2/g)^(1/3) = %.4f m\n', q, (q^2/g)^(1/3));
  if libre && hay_resalto
    Fr1 = q/(yr1*sqrt(g*yr1));
    printf('   Belanger: Fr1 = %.3f   y2 = y1/2*(sqrt(1+8 Fr1^2) - 1) = %.4f m\n', ...
           Fr1, yr1/2*(sqrt(1 + 8*Fr1^2) - 1));
    printf('   Perdida en el resalto dE = (y2-y1)^3/(4 y1 y2) = %.4f m\n', (yr2-yr1)^3/(4*yr1*yr2));
  end
  if libre
    Fra = q/(a*sqrt(g*a));
    printf('   a* = a/2*(sqrt(1+8 Fr^2) - 1) = %.4f m   (Fr en la vena = %.3f)\n', ...
           a/2*(sqrt(1 + 8*Fra^2) - 1), Fra);
  end
end
printf('===============================================================\n\n');


%% ======================= JUSTIFICACION (como se hizo) ====================
% Solo explica con los numeros de esta corrida: no cambia ningun resultado.
printf('==================== JUSTIFICACION ============================\n');
k = 1;
if Q_incog
  printf(' %d) Q INCOGNITA: lago A a %.1f m aguas arriba. Entrada sin perdidas: se conserva\n', k, L_ARRIBA);
  printf('    la ENERGIA, H_LAGO_A = E(y en el lago). Se tantea Q: para cada Q se arma la rama\n');
  printf('    de aguas abajo, la compuerta y la curva de aguas arriba, hasta cumplir\n');
  printf('    E = %.3f m  ->  Q = %.4f m3/s.\n', H_LAGO_A, Q);  k = k + 1;
end
printf(' %d) yc (Fr = 1) = %.4f m;  yn (Manning, Sf = S0) = %.4f m  ->  canal %s.\n', k, yc, yn, tipo);  k = k + 1;
if ~isnan(a_min)
  printf(' %d) a_min por rasante: tau(y) = gamma Rh S_f(y) = TAU_MAX = %.1f Pa en la vena\n', k, TAU_MAX);
  printf('    contraida (la zona mas rapida) -> a_min = %.4f m. Con a menor, y menor, v mayor -> erosiona.\n', a_min);  k = k + 1;
end
if ~isnan(yref)
  printf(' %d) Control de aguas abajo (%s): rama subcritica integrada desde x = L hasta la\n', k, CONTROL);
  printf('    compuerta con FGV -> tirante que "espera" aguas abajo: y_ref = %.4f m.\n', yref);
else
  printf(' %d) Control de aguas abajo (%s): no hay rama subcritica aguas abajo (canal S sin control alto).\n', k, CONTROL);
end
k = k + 1;
if ~isnan(a_yobj)
  printf(' %d) Abertura por tirante pedido: se tantea a hasta que la curva de aguas arriba\n', k);
  printf('    de y %.3f m a %.1f m de la compuerta -> a = %.4f m.\n', Y_ARRIBA(2), Y_ARRIBA(1), a_yobj);  k = k + 1;
end
printf(' %d) Libre o ahogada: a = %.4f m', k, a);
if ~isnan(a_star), printf(', conjugado a* = %.4f m (cantidad de movimiento)', a_star); end
printf('.\n');  k = k + 1;
if libre
  printf('    a < yc y a* >= y_ref: el resalto no puede pegarse a la compuerta -> DESCARGA LIBRE.\n');
  printf(' %d) Compuerta ideal libre: se conserva la ENERGIA entre aguas arriba y la vena:\n', k);
  printf('    E1 = E(a) = %.4f + %.4f = %.4f m -> alterno subcritico y1 = %.4f m.\n', ...
         a, Q^2/(2*g*geo(a,b,m)^2), E1, y1);  k = k + 1;
  printf(' %d) Fuerza: NO se conserva M (actua la compuerta): F = gamma (M1 - M2)\n', k);
  printf('    = %.0f*(%.4f - %.4f) = %.2f kN.\n', gam, Mom(y1,Q,b,m,g), Mom(a,Q,b,m,g), F/1000);  k = k + 1;
  printf(' %d) Aguas abajo: supercritico desde y = a, FGV hacia aguas abajo (curva %s).\n', k, nombre_curva(a,yn,yc));
  if hay_resalto
    printf('    Resalto donde conj(supercritico) = subcritico de aguas abajo: x = %.2f m,\n', xr);
    printf('    %.4f -> %.4f m. Se conserva M, se pierde E: dE = %.4f m, Pdis = %.2f kW.\n', ...
           yr1, yr2, Esp(yr1,Q,b,m,g) - Esp(yr2,Q,b,m,g), Pdis/1000);
  else
    printf('    El conjugado nunca alcanza la rama subcritica: no hay resalto en el canal.\n');
  end
  k = k + 1;
else
  printf('    a >= yc o a* < y_ref: el resalto se pega a la compuerta -> DESCARGA AHOGADA.\n');
  printf(' %d) Flujo dividido: entre la vena (2) y aguas abajo (3) se conserva M con la\n', k);
  printf('    presion del colchon: yG2*A2 + Q^2/(g Aa) = M3 = %.4f -> y2 = %.4f m.\n', M3, y2);  k = k + 1;
  printf(' %d) Entre aguas arriba (1) y la vena se conserva E: E1 = y2 + Q^2/(2g Aa^2) = %.4f m\n', k, E1);
  printf('    -> y1 = %.4f m. Fuerza F = gamma (M1 - M3) = %.2f kN; perdida = %.2f kW.\n', y1, F/1000, Pdis/1000);  k = k + 1;
end
printf(' %d) Aguas arriba: desde y1 = %.4f m se integra FGV hacia aguas arriba (rama subcritica,\n', k, y1);
printf('    curva %s).', nombre_curva(y1,yn,yc));
if ~isnan(x_llega_yn), printf(' Llega a yn a %.0f m de la compuerta.', x_llega_yn); end
if ~isnan(x_res_arriba), printf(' Canal S: resalto desde yn a %.1f m antes de la compuerta.', x_res_arriba); end
printf('\n');
if ~isnan(a_max)
  printf('    a_max libre: conj(a_max) = y_ref -> a_max = %.4f m (con a mayor se ahoga).\n', a_max);
end
printf('===============================================================\n\n');


%% =============================== GRAFICO ================================
% Panel de arriba: perfil completo. Panel de abajo: detalle compuerta/resalto.
if strcmp(CONTROL,'yn')
  if libre && hay_resalto, xfin = max(2*xr, 50); else xfin = 200; end
else
  xfin = L;
end
xini = min(xup(end), -0.1*xfin);                    % hasta donde llego la curva de aguas arriba
if libre && hay_resalto, xdet = min(xfin, max(3*xr, 20)); else xdet = min(xfin, 100); end
ytop  = 1.25*max([y1, yc, yn(~isinf(yn)), yr2(~isnan(yr2))]);
source(fullfile(MOTORES, 'fun_dibujo.m'));
azul  = [0 0.30 0.75];  rojo = [0.85 0 0];  verde = [0 0.55 0];
figure('name', ifelse_str(m == 0, 'Perfil FGV - canal rectangular', 'Perfil FGV - canal trapezoidal'));
for panel = 1:2
  subplot(2,1,panel); hold on; grid on; box on;
  if panel == 1, x1p = xini; x2p = xfin; else x1p = -0.25*xdet; x2p = xdet; end
  plot(xup, yup, '-', 'color', azul, 'linewidth', 2);
  if libre
    if hay_resalto
      ks = xsup <= xr;  plot(xsup(ks), ysup(ks), '-', 'color', azul, 'linewidth', 2);
      kb = xsub >= xr & xsub <= xfin;
      plot([xr; xsub(kb); xfin], [yr2; ysub(kb); interp1(xsub,ysub,xfin)], '-', 'color', azul, 'linewidth', 2);
      plot([xr xr], [yr1 yr2], '-', 'color', rojo, 'linewidth', 3);
    else
      ks = xsup <= xfin; plot(xsup(ks), ysup(ks), '-', 'color', azul, 'linewidth', 2);
    end
  else
    kb = xsub <= xfin;  plot([xsub(kb); xfin], [ysub(kb); interp1(xsub,ysub,xfin)], '-', 'color', azul, 'linewidth', 2);
  end
  plot([0 0], [a ytop], 'k-', 'linewidth', 4);                 % compuerta
  plot([x1p x2p], [yc yc], '--', 'color', rojo, 'linewidth', 1);
  if ~isinf(yn), plot([x1p x2p], [yn yn], '--', 'color', verde, 'linewidth', 1); end
  % ---- cotas de tirantes ----
  rot_linea(x2p, yc, sprintf('yc = %.3f ', yc), rojo);
  if ~isinf(yn), rot_linea(x1p + 0.01*(x2p - x1p), yn, sprintf('yn = %.3f', yn), verde, 'left'); end
  if panel == 1                                 % extremos del perfil
    cota_y(xup(end), 0, yup(end), sprintf('y(x=%.0f)', xup(end)), azul, 'der');
    yfin = NaN;
    if libre && ~hay_resalto, yfin = interp1(xsup, ysup, min(xfin, max(xsup))); xf = min(xfin, max(xsup));
    elseif ~isempty(xsub),     yfin = interp1(xsub, ysub, xfin);                  xf = xfin; end
    if ~isnan(yfin), cota_y(xf, 0, yfin, sprintf('y(x=%.0f)', xf), azul, 'izq', 0.25); end
    if ~isnan(x_llega_yn) && x_llega_yn > 0 && -x_llega_yn > x1p
      cota_y(-x_llega_yn, 0, yn, sprintf('llega a yn (x=%.0f)', -x_llega_yn), [0.3 0.3 0.3], 'der');
    end
  end
  % en la compuerta hay DOS tirantes: aguas arriba (izq) y aguas abajo (der)
  dxg = 0.012*(x2p - x1p);                      % separa la cota de la compuerta
  if panel == 2
  cota_y(-dxg, 0, y1, 'y1 arriba', azul, 'izq', 0.3);
  if libre
    cota_y(dxg, 0, a, 'y2 = a', rojo, 'der');
  else
    cota_y(dxg, 0, y2, 'y2 bajo comp.', rojo, 'der', 0.3);
    if ~isempty(xsub), cota_y(2.5*dxg, 0, ysub(1), 'y3 colchon', azul, 'der', 0.75); end
  end
  if libre && hay_resalto && xr <= x2p          % resalto: DOS tirantes en x = xr
    cota_y(xr, 0, yr1, 'y1', rojo, 'izq');
    cota_y(xr, 0, yr2, 'y2', rojo, 'der');
    rot_punto(xr, yr2, sprintf('resalto x = %.1f m ', xr), rojo, 'right');
  end
  end
  if panel == 1 && libre && hay_resalto         % en el general solo se ubica el resalto
    rot_punto(xr, yr2, sprintf('resalto x = %.1f', xr), rojo, 'left');
  end
  if panel == 2
    rot_linea(0, a, sprintf('compuerta a = %.3f', a), [0 0 0]);
    xlabel('x (m)   [compuerta en x = 0, aguas abajo positivo]');
    title('Detalle: compuerta y resalto');
  else
    title(sprintf('Q=%.2f  yc=%.3f (rojo)  yn=%.3f (verde)  descarga %s', Q, yc, yn, ...
          ifelse_str(libre, 'LIBRE', 'AHOGADA')));
  end
  ylabel('tirante y (m)');
  xlim([x1p x2p]); ylim([0 ytop]);
  leyenda_cotas();                              % rotulos en tabla al costado
end
if ~isempty(GUARDAR_PNG), print(GUARDAR_PNG, '-dpng', '-r110'); end


%% ========================== CALCULOS SUELTOS =============================
% Las funciones quedan cargadas despues de correr el script. Ejemplos para
% escalon / relleno / estrechamiento (escribirlos en la consola):
%   Esp(1.2,Q,b,m,g)                  energia especifica de y = 1.2
%   alterno(E,Q,b,m,g,yc,'sub')       tirante subcritico con energia E
%   alterno(E - dz,Q,b,m,g,yc,'sup')  sobre un escalon de altura dz
%   conjugado(0.5,Q,b,m,g,yc)         conjugado del resalto
%   Mom(1.2,Q,b,m,g)                  momento (m3); F = 1000*g*(M1 - M2)
%   tau(1.2,Q,b,m,n,g)                tension rasante (Pa)

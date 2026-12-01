% =========================================================================
%  motor_compuerta.m  -  MOTOR (no se corre solo: lo llama FGV.m con source)
%  Canal trapezoidal / rectangular con Q dato y COMPUERTA de fondo
%  Codigo copiado TAL CUAL de FGV_trapezoidal.m (lineas 145-357) + bloque rectangular de FGV_rectangular.m (verificado contra los resueltos).
%  Las variables de entrada las arma FGV.m a partir del bloque EDITAR ACA.
% =========================================================================
1;
source(fullfile(MOTORES, 'fun_trapecio.m'));

%% ============================== CALCULO =================================
gam = 1000*g;                                   % peso especifico (N/m3)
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
  if isempty(a), a = a_min; end
end
if isempty(a), error('Pone una abertura a, o TAU_MAX para usar a_min.'); end

% --- rama SUBCRITICA que impone el control de aguas abajo ---------------
switch CONTROL
  case 'yn'
    if esM, xsub = [0; 1e6]; ysub = [yn; yn];
    else    xsub = []; ysub = []; end         % canal S infinito: abajo sigue supercritico
    Lfin = 1e6;
  case 'caida'
    [xsub,ysub] = perfil(yc*(1+1e-3), L, 0, Q,b,m,n,S0,g,yc);   % arranca en yc en x = L
    Lfin = L;
  case 'lago'
    yL = max(h_lago, yc*(1+1e-3));                              % lago bajo -> funciona como caida
    [xsub,ysub] = perfil(yL, L, 0, Q,b,m,n,S0,g,yc);
    Lfin = L;
  otherwise
    error('CONTROL tiene que ser ''yn'', ''caida'' o ''lago''');
end
if ~isempty(xsub), [xsub,k] = sort(xsub); ysub = ysub(k); end
if ~isempty(xsub) && xsub(1) <= 1e-6, yref = interp1(xsub,ysub,0);
else yref = NaN; end                           % la rama subcritica no llega a la compuerta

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
printf(' tau en la vena contraida = %.2f Pa\n', tau(a,Q,b,m,n,g));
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


%% =============================== GRAFICO ================================
% Panel de arriba: perfil completo. Panel de abajo: detalle compuerta/resalto.
if strcmp(CONTROL,'yn')
  if libre && hay_resalto, xfin = max(2*xr, 50); else xfin = 200; end
else
  xfin = L;
end
xini = min(xup(end), -0.1*xfin);                    % hasta donde llego la curva de aguas arriba
if libre && hay_resalto, xdet = min(xfin, max(3*xr, 20)); else xdet = min(xfin, 100); end
ytop  = 1.15*max([y1, yc, yn(~isinf(yn))]);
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
      if panel == 2
        text(xr, yr2 + 0.04*ytop, sprintf('resalto x=%.1f m (%.3f -> %.3f)', xr, yr1, yr2), 'color', rojo);
      end
    else
      ks = xsup <= xfin; plot(xsup(ks), ysup(ks), '-', 'color', azul, 'linewidth', 2);
    end
  else
    kb = xsub <= xfin;  plot([xsub(kb); xfin], [ysub(kb); interp1(xsub,ysub,xfin)], '-', 'color', azul, 'linewidth', 2);
  end
  plot([0 0], [a ytop], 'k-', 'linewidth', 4);                 % compuerta
  plot([x1p x2p], [yc yc], '--', 'color', rojo, 'linewidth', 1);
  if ~isinf(yn), plot([x1p x2p], [yn yn], '--', 'color', verde, 'linewidth', 1); end
  if panel == 2
    text(0, 0.6*a, sprintf('  a = %.3f', a));
    text(0.9*x1p, y1 + 0.05*ytop, sprintf('y1 = %.3f', y1));
    xlabel('x (m)   [compuerta en x = 0, aguas abajo positivo]');
    title('Detalle: compuerta y resalto');
  else
    title(sprintf('Q=%.2f  yc=%.3f (rojo)  yn=%.3f (verde)  descarga %s', Q, yc, yn, ...
          ifelse_str(libre, 'LIBRE', 'AHOGADA')));
  end
  ylabel('tirante y (m)');
  xlim([x1p x2p]); ylim([0 ytop]);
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

% =========================================================================
%  fun_dibujo.m  -  MOTOR (no se corre solo: lo cargan los motores con source)
%  Helpers de dibujo para los perfiles de FGV.
%
%  Para que el dibujo no quede cargado, ADENTRO del grafico solo va la cota
%  (linea vertical) con un numero chico.  El texto completo
%  ("y llega 1 = 0.916 m", "yc = 1.307", "lago B = 2.300") va a una TABLA
%  al costado derecho del grafico, que arma leyenda_cotas() al cerrar cada
%  panel.  Uso en un motor:
%       cota_y(...); rot_linea(...); rot_punto(...);   % registran
%       leyenda_cotas();                               % dibuja la tabla
% =========================================================================
1;
global COTAS_LST
COTAS_LST = {};

function reg_cota(txt, col, tag)
  % agrega una fila a la tabla del panel actual
  global COTAS_LST
  if isempty(COTAS_LST), COTAS_LST = {}; end
  COTAS_LST{end+1} = struct('txt', txt, 'col', col, 'tag', tag);
end

function n = sig_num()
  % proximo numero de cota del panel
  global COTAS_LST
  n = 1;
  for i = 1:numel(COTAS_LST), if COTAS_LST{i}.tag, n = n + 1; end, end
end

function cota_y(x, zb, y, etq, col, lado, fy)
  % Cota vertical de un tirante en x: linea fondo -> superficie, triangulos
  % en los extremos y un numero al costado.  El valor va a la tabla.
  %   zb   : cota del fondo en x (0 si el grafico es de tirantes)
  %   lado : 'der' (numero a la derecha de la cota) o 'izq'
  %   fy   : altura del numero como fraccion de y (0.5 por defecto)
  % Cuando en un mismo x hay DOS tirantes (resalto, compuerta, escalon), se
  % llama dos veces: el de aguas arriba con 'izq' y el de aguas abajo con 'der'.
  if nargin < 6 || isempty(lado), lado = 'der'; end
  if nargin < 7 || isempty(fy), fy = 0.5; end
  if any(isnan([x zb y])) || any(isinf([x zb y])) || y <= 0, return; end
  plot([x x], [zb zb+y], '-', 'color', col, 'linewidth', 1.2);
  plot(x, zb+y, 'v', 'color', col, 'markerfacecolor', col, 'markersize', 5);
  plot(x, zb,   '^', 'color', col, 'markerfacecolor', col, 'markersize', 3);
  n = sig_num();
  if strcmp(lado,'der'), s = sprintf(' %d', n); ha = 'left';
  else                   s = sprintf('%d ', n); ha = 'right'; end
  text(x, zb + fy*y, s, 'color', col, 'horizontalalignment', ha, ...
       'verticalalignment', 'middle', 'fontsize', 8, 'fontweight', 'bold');
  reg_cota(sprintf('%d) %s = %.3f m', n, etq, y), col, true);
end

function rot_linea(x, yv, txt, col, ha)
  % rotulo de una linea horizontal (yc, yn, lago): va solo a la tabla, sin
  % numero (la linea ya se reconoce por el color)
  if any(isnan([x yv])) || any(isinf([x yv])), return; end
  reg_cota(['--  ' txt], col, false);
end

function rot_punto(x, yv, txt, col, ha)
  % punto notable (resalto, entra en carga, llega a yc...): numero en el
  % punto y el texto en la tabla
  if any(isnan([x yv])) || any(isinf([x yv])), return; end
  n = sig_num();
  text(x, yv, sprintf('%d', n), 'color', col, 'horizontalalignment', 'center', ...
       'verticalalignment', 'bottom', 'fontsize', 8, 'fontweight', 'bold');
  reg_cota(sprintf('%d) %s', n, strtrim(txt)), col, true);
end

function leyenda_cotas()
  % Achica el eje actual y escribe la tabla de cotas a su derecha.
  % Vacia la lista: llamarla una vez por panel, despues de dibujarlo.
  global COTAS_LST
  if isempty(COTAS_LST), return; end
  ax = gca;  p = get(ax, 'position');
  set(ax, 'position', [p(1) p(2) 0.70*p(3) p(4)]);
  n  = numel(COTAS_LST);
  dy = 0.03/p(4);                        % ~ una linea de texto, en unidades del eje
  if n*dy > 1, dy = 1/n; end
  for i = 1:n
    e = COTAS_LST{i};
    text(1.03, 1 - (i-1)*dy, e.txt, 'units', 'normalized', 'color', e.col, ...
         'horizontalalignment', 'left', 'verticalalignment', 'top', 'fontsize', 8);
  end
  COTAS_LST = {};
end

function teo(varargin)
% TEO  Buscador del teorico de HHA dentro de Octave.
%
%   teo ecuacion NPSHd        -> muestra la definicion/seccion que mejor coincide
%   teo racional vs nrcs      -> idem (no importan tildes ni mayusculas)
%   teo 3                     -> muestra el resultado 3 de la ultima busqueda
%   teo                       -> lista todos los temas disponibles
%
% Fuentes (se leen en vivo de HHA CLAUDE\RESUMEN EXAMEN\Teorico, o de esta
% misma carpeta si copiaste los .md al lado):
%   PREGUNTAS_TEORICAS.md  (respuestas cortas de examen, tienen prioridad)
%   RESUMEN_TEORICO.md     (resumen largo, partido en "Concepto", "Cuando se usa",
%                           "Trampa ...", etc.)
%
% Parado en octave_completo, antes de usarlo:  addpath motores

  persistent SEC ULT
  if isempty(SEC)
    SEC = cargar_secciones();
  end

  q = strtrim(strjoin(varargin, ' '));

  % --- sin argumentos: indice ---
  if isempty(q)
    listar_indice(SEC);
    return;
  end

  % --- numero: resultado n de la ultima busqueda ---
  n = str2double(q);
  if ~isnan(n) && n == round(n)
    if isempty(ULT)
      printf('No hay busqueda previa. Usa: teo <frase>\n');
    elseif n < 1 || n > numel(ULT)
      printf('La ultima busqueda tiene %d resultados.\n', numel(ULT));
    else
      mostrar(SEC(ULT(n)));
      listar_otros(SEC, ULT, n);
    end
    return;
  end

  % --- recargar (si editaste los .md) ---
  if strcmpi(q, 'recargar')
    SEC = cargar_secciones();
    printf('Recargadas %d secciones.\n', numel(SEC));
    return;
  end

  % --- busqueda ---
  [orden, puntaje] = buscar(SEC, q);
  if isempty(orden)
    printf('Sin coincidencias para "%s". Proba con otras palabras o "teo" para ver el indice.\n', q);
    ULT = [];
    return;
  end
  ULT = orden(1:min(10, numel(orden)));
  mostrar(SEC(ULT(1)));
  listar_otros(SEC, ULT, 1);
end

% =====================================================================
function base = carpeta_teorico()
  % Donde estan los .md del teorico. Se prueba en este orden:
  %   1) la misma carpeta que teo.m (por si copiaste los .md al lado)
  %   2) la carpeta del repo:  HHA CLAUDE\RESUMEN EXAMEN\Teorico
  %      (teo.m vive en HHA CLAUDE\optimizado claude\octave_completo\motores)
  aqui = fileparts(mfilename('fullpath'));
  cand = {aqui, fullfile(aqui, '..', '..', '..', 'RESUMEN EXAMEN', 'Teorico')};
  for k = 1:numel(cand)
    if exist(fullfile(cand{k}, 'PREGUNTAS_TEORICAS.md'), 'file')
      base = cand{k};
      return;
    end
  end
  error(['teo: no encuentro PREGUNTAS_TEORICAS.md ni en %s ni en %s.\n' ...
         'Copia los .md del teorico al lado de teo.m.'], cand{:});
end

function SEC = cargar_secciones()
  base = carpeta_teorico();
  arch = {'PREGUNTAS_TEORICAS.md', 'RESUMEN_TEORICO.md'};
  SEC = struct('archivo', {}, 'linea', {}, 'titulo', {}, 'cuerpo', {}, ...
               'ntitulo', {}, 'ncuerpo', {}, 'prioridad', {}, 'tema', {});
  for k = 1:numel(arch)
    f = fullfile(base, arch{k});
    if ~exist(f, 'file')
      warning('teo: no encuentro %s', f);
      continue;
    end
    txt = fileread(f);
    txt = strrep(txt, char(13), '');
    L = strsplit(txt, char(10), 'CollapseDelimiters', false);
    partir_negritas = (k == 2);          % el RESUMEN tiene secciones largas
    prio = (k == 1) * 8;                 % PREGUNTAS pesa un poco mas
    h = {'', '', ''};                    % niveles #, ##, ###
    encode = false;
    ini = 0; tit = ''; tema = ''; tema0 = '';
    for i = 1:numel(L)
      s = L{i};
      if strncmp(strtrim(s), '```', 3)
        encode = ~encode;
        continue;
      end
      corte = false; nuevo_tit = '';
      if ~encode
        tk = regexp(s, '^(#{1,4})\s+(.*)$', 'tokens', 'once');
        if ~isempty(tk)
          niv = min(numel(tk{1}), 3);
          h{niv} = strtrim(tk{2});
          h(niv+1:end) = {''};
          corte = true;
          nuevo_tit = h{niv};
          if niv >= 2, tema = h{2}; else, tema = h{1}; end
          if niv == 3, nuevo_tit = h{3}; end
        elseif partir_negritas && strncmp(s, '**', 2) && i > 1 && isempty(strtrim(L{i-1}))
          neg = regexp(s, '^\*\*(.*?)\*\*', 'tokens', 'once');
          if ~isempty(neg)
            corte = true;
            padre = h{3}; if isempty(padre), padre = h{2}; end
            nuevo_tit = [padre '  >  ' recortar(neg{1}, 70)];
          end
        end
      end
      if corte
        SEC = agregar(SEC, arch{k}, ini, tit, L, ini, i-1, prio, tema0);
        ini = i; tit = nuevo_tit; tema0 = tema;
      end
    end
    SEC = agregar(SEC, arch{k}, ini, tit, L, ini, numel(L), prio, tema0);
  end
end

function SEC = agregar(SEC, archivo, linea, titulo, L, a, b, prio, tema)
  if a < 1 || isempty(titulo), return; end
  cuerpo = strjoin(L(a:b), char(10));
  if numel(strtrim(regexprep(cuerpo, '^[^\n]*', ''))) < 3, return; end  % solo titulo
  k = numel(SEC) + 1;
  SEC(k).archivo  = archivo;
  SEC(k).linea    = linea;
  SEC(k).titulo   = titulo;
  SEC(k).cuerpo   = cuerpo;
  SEC(k).ntitulo  = normalizar(titulo);
  SEC(k).ncuerpo  = normalizar(cuerpo);
  SEC(k).prioridad = prio;
  SEC(k).tema     = tema;
end

% =====================================================================
function [orden, puntaje] = buscar(SEC, q)
  nq = normalizar(q);
  pal = regexp(nq, '[a-z0-9_]+', 'match');
  stop = {'de','la','el','los','las','del','y','e','en','que','por','para','un', ...
          'una','con','a','o','se','lo','al','como','es','su','sus','me','dame', ...
          'definicion','definir','define','que','cual','cuales','explicar'};
  pal = pal(~ismember(pal, stop));
  if isempty(pal), pal = regexp(nq, '[a-z0-9_]+', 'match'); end
  pal = cellfun(@raiz, pal, 'UniformOutput', false);
  [~, iu] = unique(pal); pal = pal(sort(iu));
  frase = strjoin(pal, ' ');

  puntaje = zeros(1, numel(SEC));
  for k = 1:numel(SEC)
    t = SEC(k).ntitulo; c = SEC(k).ncuerpo;
    p = 0; en_titulo = 0; en_algo = 0;
    for j = 1:numel(pal)
      w = pal{j};
      if ~isempty(strfind(t, w))
        p = p + 10; en_titulo = en_titulo + 1; en_algo = en_algo + 1;
      end
      nc = numel(strfind(c, w));
      if nc > 0
        p = p + min(nc, 5);
        if isempty(strfind(t, w)), en_algo = en_algo + 1; end
      end
    end
    if en_algo == 0, continue; end
    if en_titulo == numel(pal), p = p + 20; end           % todas en el titulo
    if en_algo == numel(pal),   p = p + 8;  end           % todas en algun lado
    if numel(pal) > 1 && ~isempty(strfind(t, frase)), p = p + 15; end
    p = p + SEC(k).prioridad;
    if ~isempty(strfind(t, '>  concepto')), p = p + 3; end   % la definicion primero
    puntaje(k) = p;
  end
  [ps, orden] = sort(puntaje, 'descend');
  orden = orden(ps > 0);
  % descartar resultados muy por debajo del mejor
  if ~isempty(orden)
    orden = orden(puntaje(orden) >= 0.25 * puntaje(orden(1)));
  end
  puntaje = puntaje(orden);
end

function w = raiz(w)
  % plural -> singular, para que "bombas" encuentre "bomba"
  if numel(w) > 5 && strcmp(w(end-1:end), 'es')
    w = w(1:end-2);
  elseif numel(w) > 4 && w(end) == 's'
    w = w(1:end-1);
  end
end

% =====================================================================
function s = normalizar(s)
  % ojo: lower() de Octave 5.2 avisa "UMAP multi-byte" con UTF-8; se baja a mano
  % UTF-8 (lo que sale de fileread y de la GUI de Octave)
  u = {[195 161],'a'; [195 169],'e'; [195 173],'i'; [195 179],'o'; [195 186],'u'; ...
       [195 129],'a'; [195 137],'e'; [195 141],'i'; [195 147],'o'; [195 154],'u'; ...
       [195 177],'n'; [195 145],'n'; [195 188],'u'; [195 156],'u'};
  for k = 1:size(u, 1)
    s = strrep(s, char(u{k,1}), u{k,2});
  end
  % Latin-1 por si la consola manda un byte suelto
  l = {225,'a'; 233,'e'; 237,'i'; 243,'o'; 250,'u'; 193,'a'; 201,'e'; 205,'i'; ...
       211,'o'; 218,'u'; 241,'n'; 209,'n'; 252,'u'};
  for k = 1:size(l, 1)
    s(s == char(l{k,1})) = l{k,2};
  end
  m = (s >= 'A' & s <= 'Z');
  s(m) = char(s(m) + 32);
end

function s = recortar(s, n)
  if numel(s) > n, s = [s(1:n-3) '...']; end
end

% =====================================================================
function mostrar(S)
  printf('\n');
  printf('%s\n', repmat('=', 1, 72));
  printf('  %s\n', limpiar(S.titulo));
  printf('  [%s, linea %d]\n', S.archivo, S.linea);
  printf('%s\n', repmat('=', 1, 72));
  c = S.cuerpo;
  c = regexprep(c, '^[^\n]*\n?', '', 'once');   % saca la linea del titulo
  c = limpiar(c);
  c = regexprep(c, '\n{3,}', "\n\n");
  c = regexprep(c, '\n?-{3,}\s*$', '');
  printf('%s\n', strtrim(c));
  printf('%s\n', repmat('-', 1, 72));
end

function listar_otros(SEC, ULT, actual)
  otros = 1:numel(ULT); otros(otros == actual) = [];
  if isempty(otros), return; end
  printf('Otros resultados (escribi  teo N  para verlos):\n');
  for j = otros(1:min(7, numel(otros)))
    S = SEC(ULT(j));
    if strncmp(S.archivo, 'PREG', 4), f = 'PREG'; else, f = 'RESU'; end
    t = limpiar(S.titulo);
    k = strfind(t, '  >  ');
    if ~isempty(k)
      % "B5. Metodo NRCS ... > Concepto." -> recorta el padre, no el bloque
      padre = regexp(t(1:k(1)-1), '^\S+', 'match', 'once');   % "B5."
      t = [padre ' > ' t(k(1)+5:end)];
    end
    printf('  %2d. [%s] %s\n', j, f, recortar(t, 80));
  end
  printf('\n');
end

function listar_indice(SEC)
  printf('\nTemas disponibles (busca con:  teo <palabras>)\n');
  ult = '';
  for k = 1:numel(SEC)
    S = SEC(k);
    if strncmp(S.archivo, 'PREG', 4)
      if ~strcmp(S.tema, ult)
        printf('\n  -- PREGUNTAS: %s\n', limpiar(S.tema)); ult = S.tema;
      end
      if isempty(strfind(S.titulo, '  >  ')) && ~strcmp(S.titulo, S.tema)
        printf('       %s\n', recortar(limpiar(S.titulo), 90));
      end
    else
      if ~strcmp(S.tema, ult)
        printf('  -- RESUMEN: %s\n', limpiar(S.tema)); ult = S.tema;
      end
    end
  end
  printf('\n');
end

function s = limpiar(s)
  s = strrep(s, '**', '');
  s = regexprep(s, '(^|\n)> ', '$1');
  s = strrep(s, '`', '');
end

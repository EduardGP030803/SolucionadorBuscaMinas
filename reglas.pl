% ======================================================================
%  REGLAS: solo razonan; no abren ni marcan nada
% ======================================================================
%  Cada deduccion es un termino: deduccion(Tipo, F-C, Regla, Texto)
%    Tipo = segura | mina        Texto = explicacion ya escrita
%  Las reglas se prueban de la mas simple a la mas fuerte; deducir/1 devuelve
%  las deducciones de la primera que encuentre algo, o [] si ninguna sirve.
%    1 numero sin minas pendientes   -> sus vecinas tapadas son seguras
%    2 minas pendientes = tapadas    -> todas son mina
%    3 subconjuntos entre dos numeros
%    4 conteo con el total de minas
%    5 frontera completa + total de minas con CLP(FD) (ecuaciones 0/1, prueba por
%      contradiccion); tambien decide las casillas que ningun numero toca

:- module(reglas, [
    deducir/1,
    texto_casillas/2
]).

:- use_module(tablero).
:- use_module(library(clpfd)).

% ----------------------------------------------------------------------
%  Formato unico de casillas en los mensajes
% ----------------------------------------------------------------------
texto_casillas(Casillas, Texto) :-
    maplist(texto_casilla, Casillas, Partes),
    atomic_list_concat(Partes, ' ', Texto).

texto_casilla(F-C, Texto) :-
    format(atom(Texto), '(~w,~w)', [F, C]).

% ----------------------------------------------------------------------
%  Regla 1: a un numero no le faltan minas -> sus vecinas tapadas son seguras
% ----------------------------------------------------------------------
regla1(F, C, Seguras) :-
    numero(F, C, _),
    minas_faltantes(F, C, 0),
    vecinas_cubiertas(F, C, Seguras),
    Seguras \= [].

deducciones_regla1(Lista) :-
    findall(deduccion(segura, F2-C2, regla1, Texto),
            (   regla1(F, C, Seguras),
                member(F2-C2, Seguras),
                numero(F, C, N),
                contar_banderas(F, C, B),
                format(atom(Texto),
                       'La casilla (~w,~w) muestra ~w y ya tiene ~w mina(s) marcada(s): (~w,~w) es SEGURA.',
                       [F, C, N, B, F2, C2])
            ),
            Todas),
    quitar_repetidas(Todas, Lista).

% ----------------------------------------------------------------------
%  Regla 2: minas pendientes = casillas tapadas -> todas son mina
% ----------------------------------------------------------------------
regla2(F, C, Minas) :-
    numero(F, C, _),
    minas_faltantes(F, C, Faltan),
    Faltan > 0,
    vecinas_cubiertas(F, C, Minas),
    length(Minas, Faltan).

deducciones_regla2(Lista) :-
    findall(deduccion(mina, F2-C2, regla2, Texto),
            (   regla2(F, C, Minas),
                member(F2-C2, Minas),
                numero(F, C, N),
                contar_banderas(F, C, B),
                length(Minas, K),
                format(atom(Texto),
                       'La casilla (~w,~w) muestra ~w, tiene ~w marcada(s) y solo ~w tapada(s): todas son mina, asi que (~w,~w) es MINA.',
                       [F, C, N, B, K, F2, C2])
            ),
            Todas),
    quitar_repetidas(Todas, Lista).

% ----------------------------------------------------------------------
%  Regla 3: si las tapadas de A estan dentro de las de B, las minas que le
%  faltan a B de mas solo pueden estar en las tapadas extra de B.
% ----------------------------------------------------------------------
regla3(F1, C1, F2, C2, info(Ha, Fa, Fb, Dif, Tipo)) :-
    numero(F1, C1, _),
    minas_faltantes(F1, C1, Fa),
    vecinas_cubiertas(F1, C1, Ha),
    Ha \= [],
    numero(F2, C2, _),
    \+ ( F1 =:= F2, C1 =:= C2 ),
    abs(F1 - F2) =< 2,
    abs(C1 - C2) =< 2,
    minas_faltantes(F2, C2, Fb),
    vecinas_cubiertas(F2, C2, Hb),
    subset(Ha, Hb),
    subtract(Hb, Ha, Dif),
    Dif \= [],
    Resta is Fb - Fa,
    length(Dif, K),
    (   Resta =:= 0
    ->  Tipo = segura
    ;   Resta =:= K
    ->  Tipo = mina
    ).

deducciones_regla3(Lista) :-
    findall(deduccion(Tipo, F-C, regla3, Texto),
            (   regla3(F1, C1, F2, C2, info(Ha, Fa, Fb, Dif, Tipo)),
                member(F-C, Dif),
                texto_regla3(Tipo, F, C, F1, C1, F2, C2, Ha, Fa, Fb, Dif, Texto)
            ),
            Todas),
    quitar_repetidas(Todas, Lista).

texto_regla3(segura, F, C, F1, C1, F2, C2, Ha, Fa, Fb, Dif, Texto) :-
    texto_casillas(Ha, THa),
    texto_casillas(Dif, TDif),
    format(atom(Texto),
           'Las tapadas de (~w,~w) son ~w (faltan ~w) y estan todas dentro de las de (~w,~w) (faltan ~w). Las casillas extra ~w no tienen mina: (~w,~w) es SEGURA.',
           [F1, C1, THa, Fa, F2, C2, Fb, TDif, F, C]).
texto_regla3(mina, F, C, F1, C1, F2, C2, Ha, Fa, Fb, Dif, Texto) :-
    texto_casillas(Ha, THa),
    texto_casillas(Dif, TDif),
    length(Dif, K),
    Resta is Fb - Fa,
    format(atom(Texto),
           'Las tapadas de (~w,~w) son ~w (faltan ~w) y estan todas dentro de las de (~w,~w) (faltan ~w). Las ~w casilla(s) extra ~w contienen las ~w mina(s) de diferencia: (~w,~w) es MINA.',
           [F1, C1, THa, Fa, F2, C2, Fb, K, TDif, Resta, F, C]).

% ----------------------------------------------------------------------
%  Regla 4: conteo con el total de minas
% ----------------------------------------------------------------------
deducciones_regla4(Lista) :-
    findall(x, bandera(_, _), Banderas),
    length(Banderas, NumBanderas),
    total_minas(Total),
    Restantes is Total - NumBanderas,
    findall(F-C, cubierta(F, C), Cubiertas),
    length(Cubiertas, NumCubiertas),
    NumCubiertas > 0,
    (   Restantes =:= 0
    ->  Tipo = segura
    ;   Restantes =:= NumCubiertas
    ->  Tipo = mina
    ),
    findall(deduccion(Tipo, F-C, regla4, Texto),
            (   member(F-C, Cubiertas),
                texto_regla4(Tipo, F, C, Total, NumBanderas, NumCubiertas, Texto)
            ),
            Lista).

texto_regla4(segura, F, C, Total, Banderas, _, Texto) :-
    format(atom(Texto),
           'El tablero tiene ~w mina(s) y ya hay ~w marcada(s): no queda ninguna por encontrar, asi que (~w,~w) es SEGURA.',
           [Total, Banderas, F, C]).
texto_regla4(mina, F, C, Total, Banderas, Cubiertas, Texto) :-
    format(atom(Texto),
           'El tablero tiene ~w mina(s), ya hay ~w marcada(s) y quedan ~w casilla(s) sin deducir: todas son mina, asi que (~w,~w) es MINA.',
           [Total, Banderas, Cubiertas, F, C]).

% ----------------------------------------------------------------------
%  Regla 5: frontera completa + total de minas con CLP(FD)
%  Cada casilla tapada junto a un numero (frontera) es una variable 0/1 (1 = mina) y
%  cada numero una ecuacion. Las tapadas que ningun numero toca (interior) se cuentan
%  juntas en una variable K, y la suma de todo debe ser igual a las minas que faltan
%  por encontrar. Una casilla es mina (o segura) si NO existe ninguna configuracion
%  valida donde sea lo contrario; el interior es seguro (o todo mina) si K vale
%  siempre 0 (o siempre todas). Solo si la frontera tiene 50 casillas o menos.
% ----------------------------------------------------------------------
frontera_datos(Restricciones, Frontera, Interior) :-
    findall(restriccion(F, C, H, Faltan),
            (   numero(F, C, _),
                vecinas_cubiertas(F, C, H),
                H \= [],
                minas_faltantes(F, C, Faltan)
            ),
            Restricciones),
    Restricciones \= [],
    findall(H, member(restriccion(_, _, H, _), Restricciones), ListasH),
    append(ListasH, Juntas),
    sort(Juntas, Frontera),
    length(Frontera, N),
    N =< 50,
    findall(F-C, ( cubierta(F, C), \+ memberchk(F-C, Frontera) ), Interior0),
    sort(Interior0, Interior).

% configurar_frontera(+Restricciones, +Frontera, +NumInterior, +Restantes, -Pares, -Todas, -K)
% Pares: (F-C)-Variable de cada casilla de la frontera. Todas = [K | Variables].
configurar_frontera(Restricciones, Frontera, NumInterior, Restantes, Pares, Todas, K) :-
    length(Frontera, N),
    length(Vars, N),
    Vars ins 0..1,
    pairs_keys_values(Pares, Frontera, Vars),
    maplist(poner_restriccion(Pares), Restricciones),
    K in 0..NumInterior,
    Todas = [K | Vars],
    sum(Todas, #=, Restantes).

poner_restriccion(Pares, restriccion(_, _, H, Faltan)) :-
    maplist(valor_de(Pares), H, Vs),
    sum(Vs, #=, Faltan).

valor_de(Pares, Casilla, Var) :-
    memberchk(Casilla-Var, Pares).

% puede(+Todas, +X, +Valor): existe una configuracion valida con X = Valor.
puede(Todas, X, Valor) :-
    \+ \+ ( X = Valor, labeling([ff], Todas) ).

% puede_meta(+Todas, +Meta): existe una configuracion valida que cumple Meta.
puede_meta(Todas, Meta) :-
    \+ \+ ( call(Meta), labeling([ff], Todas) ).

clasificar(Todas, X, Tipo) :-
    (   \+ puede(Todas, X, 0)
    ->  Tipo = mina
    ;   \+ puede(Todas, X, 1)
    ->  Tipo = segura
    ).

clasificar_interior(Todas, K, NumInterior, Tipo) :-
    (   \+ puede_meta(Todas, K #> 0)
    ->  Tipo = segura
    ;   \+ puede_meta(Todas, K #< NumInterior)
    ->  Tipo = mina
    ).

deducciones_regla5(Lista) :-
    frontera_datos(Restricciones, Frontera, Interior),
    length(Frontera, N),
    length(Interior, NumInterior),
    total_minas(Total),
    findall(x, bandera(_, _), Banderas),
    length(Banderas, NumBanderas),
    Restantes is Total - NumBanderas,
    configurar_frontera(Restricciones, Frontera, NumInterior, Restantes, Pares, Todas, K),
    \+ \+ labeling([ff], Todas),
    findall(deduccion(Tipo, F-C, regla5, Texto),
            (   member((F-C)-X, Pares),
                clasificar(Todas, X, Tipo),
                texto_regla5(Tipo, F, C, N, Restantes, Texto)
            ),
            ListaFrontera),
    (   NumInterior > 0,
        clasificar_interior(Todas, K, NumInterior, TipoInterior)
    ->  findall(deduccion(TipoInterior, F-C, regla5, Texto),
                (   member(F-C, Interior),
                    texto_interior(TipoInterior, F, C, NumInterior, Restantes, Texto)
                ),
                ListaInterior)
    ;   ListaInterior = []
    ),
    append(ListaFrontera, ListaInterior, Lista).

texto_regla5(mina, F, C, N, Restantes, Texto) :-
    format(atom(Texto),
           'Considerando a la vez los numeros que tocan las ~w casillas de la frontera y las ~w mina(s) que faltan por encontrar, no existe ninguna configuracion valida en la que (~w,~w) sea segura: es MINA.',
           [N, Restantes, F, C]).
texto_regla5(segura, F, C, N, Restantes, Texto) :-
    format(atom(Texto),
           'Considerando a la vez los numeros que tocan las ~w casillas de la frontera y las ~w mina(s) que faltan por encontrar, no existe ninguna configuracion valida en la que (~w,~w) tenga mina: es SEGURA.',
           [N, Restantes, F, C]).

texto_interior(segura, F, C, NumInterior, Restantes, Texto) :-
    format(atom(Texto),
           'Los numeros de la frontera necesitan todas las ~w mina(s) que faltan por encontrar: ninguna de las ~w casillas que no toca ningun numero puede tener mina, asi que (~w,~w) es SEGURA.',
           [Restantes, NumInterior, F, C]).
texto_interior(mina, F, C, NumInterior, Restantes, Texto) :-
    format(atom(Texto),
           'Faltan ~w mina(s) y los numeros de la frontera no pueden llevarse ninguna: las ~w casillas que no toca ningun numero son todas mina, asi que (~w,~w) es MINA.',
           [Restantes, NumInterior, F, C]).

% ----------------------------------------------------------------------
%  Utilidad: una sola deduccion por casilla (se queda con la primera)
% ----------------------------------------------------------------------
quitar_repetidas([], []).
quitar_repetidas([D | Resto], [D | Sin]) :-
    D = deduccion(_, Casilla, _, _),
    exclude(misma_casilla(Casilla), Resto, Filtrado),
    quitar_repetidas(Filtrado, Sin).

misma_casilla(Casilla, deduccion(_, Casilla, _, _)).

% ----------------------------------------------------------------------
%  deducir(-Deducciones): la primera regla que encuentra algo (o [])
% ----------------------------------------------------------------------
deducir(Deducciones) :-
    (   deducciones_regla1(D), D \== []
    ->  Deducciones = D
    ;   deducciones_regla2(D), D \== []
    ->  Deducciones = D
    ;   deducciones_regla3(D), D \== []
    ->  Deducciones = D
    ;   deducciones_regla4(D), D \== []
    ->  Deducciones = D
    ;   deducciones_regla5(D), D \== []
    ->  Deducciones = D
    ;   Deducciones = []
    ).

% ======================================================================
%  TABLERO VISIBLE: lo unico que el solver puede ver
% ======================================================================
%  Cada casilla esta en exactamente uno de estos 4 estados:
%    numero(F,C,N)   abierta, muestra N       cubierta(F,C)  tapada sin deducir
%    segura(F,C)     deducida segura          bandera(F,C)   mina deducida
%  Coordenadas (Fila, Columna) desde 1; (1,1) es la esquina superior izquierda.

:- module(tablero, [
    dimension/2,
    numero/3,
    cubierta/2,
    bandera/2,
    segura/2,
    total_minas/1,
    crear_tablero_vacio/3,
    mostrar_tablero/0,
    vecino/4,
    vecinas_cubiertas/3,
    contar_banderas/3,
    minas_faltantes/3,
    marcar_segura/2,
    marcar_mina/2,
    revelar_numero/3
]).

:- dynamic dimension/2, numero/3, cubierta/2, bandera/2, segura/2, total_minas/1.

limpiar_tablero :-
    retractall(dimension(_, _)),
    retractall(numero(_, _, _)),
    retractall(cubierta(_, _)),
    retractall(bandera(_, _)),
    retractall(segura(_, _)),
    retractall(total_minas(_)).

% crear_tablero_vacio(+Filas, +Columnas, +TotalMinas): todo cubierto.
crear_tablero_vacio(NumFilas, NumColumnas, TotalMinas) :-
    limpiar_tablero,
    assertz(dimension(NumFilas, NumColumnas)),
    assertz(total_minas(TotalMinas)),
    forall(( between(1, NumFilas, F), between(1, NumColumnas, C) ),
           assertz(cubierta(F, C))).

% vecino(+F, +C, ?F2, ?C2): (F2,C2) es una de las hasta 8 casillas vecinas.
vecino(F, C, F2, C2) :-
    dimension(NumFilas, NumColumnas),
    member(DF, [-1, 0, 1]),
    member(DC, [-1, 0, 1]),
    \+ ( DF =:= 0, DC =:= 0 ),
    F2 is F + DF,
    C2 is C + DC,
    F2 >= 1, F2 =< NumFilas,
    C2 >= 1, C2 =< NumColumnas.

vecinas_cubiertas(F, C, Lista) :-
    findall(F2-C2, ( vecino(F, C, F2, C2), cubierta(F2, C2) ), Lista).

contar_banderas(F, C, N) :-
    findall(x, ( vecino(F, C, F2, C2), bandera(F2, C2) ), Lista),
    length(Lista, N).

% minas_faltantes(+F, +C, -Faltan): lo que muestra el numero menos las banderas.
minas_faltantes(F, C, Faltan) :-
    numero(F, C, N),
    contar_banderas(F, C, Banderas),
    Faltan is N - Banderas.

% Cambios de estado de una casilla (si ya no estaba cubierta, no hacen nada).
marcar_segura(F, C) :-
    (   retract(cubierta(F, C))
    ->  assertz(segura(F, C))
    ;   true
    ).

marcar_mina(F, C) :-
    (   retract(cubierta(F, C))
    ->  assertz(bandera(F, C))
    ;   true
    ).

revelar_numero(F, C, N) :-
    (   retract(cubierta(F, C))
    ->  true
    ;   retract(segura(F, C))
    ->  true
    ;   true
    ),
    assertz(numero(F, C, N)).

% mostrar_tablero: numero, b = bandera (mina), s = segura sin abrir, c = cubierta.
simbolo(F, C, N) :- numero(F, C, N), !.
simbolo(F, C, b) :- bandera(F, C), !.
simbolo(F, C, s) :- segura(F, C), !.
simbolo(F, C, c) :- cubierta(F, C).

mostrar_tablero :-
    dimension(NumFilas, NumColumnas),
    forall(between(1, NumFilas, F),
           (   forall(between(1, NumColumnas, C),
                      (   simbolo(F, C, S), write(S), write(' ') )),
               nl
           )).

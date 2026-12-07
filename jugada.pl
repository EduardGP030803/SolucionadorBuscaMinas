% ======================================================================
%  JUGADA: la primera jugada (la da el usuario o la busca el programa)
% ======================================================================
%  La primera jugada siempre debe ser una casilla con 0 (sin mina y sin minas
%  alrededor). Si el usuario no da ninguna, se prueba cada 0 en silencio hasta
%  encontrar uno con el que el tablero se resuelva por completo; no se muestra
%  nada de los intentos, solo la jugada encontrada.
%  Todos los 0 de una misma zona abren exactamente lo mismo, asi que cuando un
%  intento falla se saltan los 0 que ese intento ya abrio (daria el mismo resultado).

:- module(jugada, [
    error_jugada/3,
    buscar_jugada/2
]).

:- use_module(tablero, [dimension/2, numero/3]).
:- use_module(mundo, [ceros/1, abrir/2, reiniciar_tablero/0]).
:- use_module(solver, [analizar/3, nivel_de/2]).

% error_jugada(+F, +C, -Mensaje): Mensaje explica por que (F,C) no sirve como
% primera jugada; falla si la jugada es valida. Requiere un mundo cargado.
error_jugada(F, C, 'Esa casilla esta fuera del tablero.') :-
    dimension(NumFilas, NumColumnas),
    \+ ( between(1, NumFilas, F), between(1, NumColumnas, C) ),
    !.
error_jugada(F, C, 'La primera jugada debe ser una casilla con 0 (sin minas alrededor).') :-
    ceros(Ceros),
    \+ memberchk(F-C, Ceros).

% buscar_jugada(?Nivel, -Jugada): Jugada = F-C, el primer 0 con el que se resuelve todo.
% Nivel sin valor: cualquier dificultad (queda con la obtenida). Con valor: solo si la
% resolucion tiene esa dificultad. Falla si ningun 0 lo consigue.
buscar_jugada(Nivel, Jugada) :-
    ceros(Ceros),
    probar_ceros(Ceros, Nivel, Jugada).

probar_ceros([F-C | Resto], Nivel, Jugada) :-
    reiniciar_tablero,
    abrir(F, C),
    findall(F2-C2, numero(F2, C2, _), Abiertas),
    analizar(Estado, _, Puntaje),
    nivel_de(Puntaje, NivelObtenido),
    (   Estado == resuelto,
        Nivel = NivelObtenido
    ->  Jugada = F-C
    ;   subtract(Resto, Abiertas, Pendientes),
        probar_ceros(Pendientes, Nivel, Jugada)
    ).

% ======================================================================
%  GENERADOR: crea un tablero al azar con solucion logica garantizada
% ======================================================================
%  El usuario da las dimensiones y, si quiere, una dificultad (facil, medio o dificil).
%  El codigo decide cuantas minas poner: 12 %, 15 % o 17 % de las casillas segun la
%  dificultad (15 % si no se pide). Cada candidato se acepta solo si existe una primera
%  jugada (un 0) con la que se resuelve por completo (buscar_jugada de jugada.pl, el
%  mismo criterio que usa la opcion de resolver) y no esta ya en el archivo.
%  Si con esa cantidad de minas no sale ninguno en los intentos permitidos, se
%  prueba con una mina menos, asi que casi nunca falla. La semilla aleatoria cambia
%  en cada ejecucion.

:- module(generador, [
    dimensiones_validas/2,
    generar/5
]).

:- use_module(library(random)).
:- use_module(mundo, [cargar_mundo/1, filas_completas/1]).
:- use_module(jugada, [buscar_jugada/2]).
:- use_module(validacion, [lado_maximo/1, repetido/2]).

:- initialization(set_random(seed(random))).

intentos(50).      % candidatos por cada cantidad de minas
lado_minimo(4).

dimensiones_validas(NumFilas, NumColumnas) :-
    lado_maximo(Max),
    lado_minimo(Min),
    integer(NumFilas), integer(NumColumnas),
    NumFilas >= Min, NumFilas =< Max,
    NumColumnas >= Min, NumColumnas =< Max.

% generar(+Filas, +Columnas, ?Nivel, +Existentes, -TableroCompleto)
% Nivel: facil, medio o dificil; sin valor = cualquiera (al terminar queda con el
% nivel obtenido). Existentes: tableros ya guardados, tablero(Nombre, Filas).
% TableroCompleto: lista de filas con numeros y x (mina), listo para guardar.
generar(NumFilas, NumColumnas, Nivel, Existentes, TableroCompleto) :-
    minas_para(NumFilas, NumColumnas, Nivel, NumMinas),
    buscar(NumFilas, NumColumnas, NumMinas, Nivel, Existentes, Mundo),
    cargar_mundo(Mundo),
    filas_completas(TableroCompleto).

densidad_nivel(facil, 0.12).
densidad_nivel(medio, 0.15).
densidad_nivel(dificil, 0.17).

minas_para(NumFilas, NumColumnas, Nivel, NumMinas) :-
    (   nonvar(Nivel),
        densidad_nivel(Nivel, D)
    ->  Densidad = D
    ;   Densidad = 0.15
    ),
    Casillas is NumFilas * NumColumnas,
    Base is round(Densidad * Casillas),
    NumMinas is max(1, min(Base, Casillas - 1)).

buscar(NumFilas, NumColumnas, NumMinas, Nivel, Existentes, Mundo) :-
    (   intentar(NumFilas, NumColumnas, NumMinas, Nivel, 1, Existentes, Mundo)
    ->  true
    ;   NumMinas > 1,
        Menos is NumMinas - 1,
        buscar(NumFilas, NumColumnas, Menos, Nivel, Existentes, Mundo)
    ).

intentar(NumFilas, NumColumnas, NumMinas, Nivel, N, Existentes, Mundo) :-
    intentos(Max),
    N =< Max,
    mundo_aleatorio(NumFilas, NumColumnas, NumMinas, Candidato),
    (   \+ repetido(Existentes, Candidato),
        cargar_mundo(Candidato),
        buscar_jugada(Nivel, _)
    ->  Mundo = Candidato
    ;   N2 is N + 1,
        intentar(NumFilas, NumColumnas, NumMinas, Nivel, N2, Existentes, Mundo)
    ).

% mundo_aleatorio(+Filas, +Columnas, +Minas, -Mundo): mezcla todas las casillas
% y toma las primeras como minas (asi nunca se repite una posicion).
mundo_aleatorio(NumFilas, NumColumnas, NumMinas, Filas) :-
    findall(F-C, ( between(1, NumFilas, F), between(1, NumColumnas, C) ), Todas),
    random_permutation(Todas, Mezcladas),
    length(Minas, NumMinas),
    append(Minas, _, Mezcladas),
    findall(Fila,
            (   between(1, NumFilas, F),
                findall(S,
                        (   between(1, NumColumnas, C),
                            (   memberchk(F-C, Minas) ->  S = x ;   S = o )
                        ),
                        Fila)
            ),
            Filas).

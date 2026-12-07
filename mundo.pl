% ======================================================================
%  MUNDO: el tablero REAL (las minas) y la accion de abrir casillas
% ======================================================================
%  El solver nunca ve mina_real/2: solo puede pedir abrir/2 y recibir el numero.

:- module(mundo, [
    es_mina/1,
    cargar_mundo/1,
    abrir/2,
    ceros/1,
    reiniciar_tablero/0,
    filas_completas/1
]).

:- use_module(tablero).

:- dynamic mina_real/2.

% En el archivo una mina se escribe x (o b, como una bandera).
es_mina(x).
es_mina(b).

% cargar_mundo(+Filas): guarda las minas y crea el tablero visible, todo cubierto.
cargar_mundo(Filas) :-
    retractall(mina_real(_, _)),
    length(Filas, NumFilas),
    Filas = [PrimeraFila | _],
    length(PrimeraFila, NumColumnas),
    forall(( nth1(F, Filas, Fila), nth1(C, Fila, S), es_mina(S) ),
           assertz(mina_real(F, C))),
    findall(x, mina_real(_, _), ListaMinas),
    length(ListaMinas, Total),
    crear_tablero_vacio(NumFilas, NumColumnas, Total).

minas_alrededor(F, C, N) :-
    findall(x, ( vecino(F, C, F2, C2), mina_real(F2, C2) ), Lista),
    length(Lista, N).

% abrir(+F, +C): abre una casilla; si es un 0, abre tambien sus vecinas.
% Si fuera una mina lanza una excepcion (solo ocurriria si el solver razonara mal).
abrir(F, C) :-
    numero(F, C, _),
    !.
abrir(F, C) :-
    mina_real(F, C),
    !,
    throw(mina_abierta(F, C)).
abrir(F, C) :-
    minas_alrededor(F, C, N),
    revelar_numero(F, C, N),
    (   N =:= 0
    ->  forall(vecino(F, C, F2, C2), abrir(F2, C2))
    ;   true
    ).

% ceros(-Lista): casillas F-C sin mina y con 0 minas alrededor (por filas).
% La primera jugada siempre debe ser una de ellas.
ceros(Lista) :-
    dimension(NumFilas, NumColumnas),
    findall(F-C,
            (   between(1, NumFilas, F),
                between(1, NumColumnas, C),
                \+ mina_real(F, C),
                minas_alrededor(F, C, 0)
            ),
            Lista).

% reiniciar_tablero: tablero visible todo cubierto otra vez (mismo mundo).
reiniciar_tablero :-
    dimension(NumFilas, NumColumnas),
    total_minas(Total),
    crear_tablero_vacio(NumFilas, NumColumnas, Total).

simbolo_real(F, C, x) :- mina_real(F, C), !.
simbolo_real(F, C, N) :- minas_alrededor(F, C, N).

% filas_completas(-Filas): el tablero real como lista de filas (numeros y x).
filas_completas(Filas) :-
    dimension(NumFilas, NumColumnas),
    findall(Fila,
            (   between(1, NumFilas, F),
                findall(S,
                        ( between(1, NumColumnas, C), simbolo_real(F, C, S) ),
                        Fila)
            ),
            Filas).

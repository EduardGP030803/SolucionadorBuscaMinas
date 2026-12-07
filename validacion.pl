% ======================================================================
%  VALIDACION: lee los tableros del archivo de texto, los valida y los guarda
% ======================================================================
%  Formato del archivo (ver tableros.txt):
%    - una linea con el nombre del tablero y debajo una linea por fila;
%    - casillas: numero 0-8, x (mina; tambien vale b) u o (vacia, sin numero);
%      pueden ir separadas por espacios o juntas;
%    - una linea en blanco entre un tablero y el siguiente;
%    - las lineas que empiezan con # se ignoran.

:- module(validacion, [
    lado_maximo/1,
    leer_tableros/2,
    validar_tablero/2,
    guardar_tablero/3,
    escribir_tablero/2,
    nombre_libre/2,
    repetido/2
]).

:- use_module(mundo, [es_mina/1]).

lado_maximo(30).

% ----------------------------------------------------------------------
%  Lectura del archivo: lista de tablero(Nombre, Filas)
% ----------------------------------------------------------------------
leer_tableros(Archivo, Tableros) :-
    (   exists_file(Archivo)
    ->  read_file_to_string(Archivo, Texto, []),
        split_string(Texto, "\n", "\r\t ", Lineas0),
        maplist(quitar_comentario, Lineas0, Lineas),
        bloques(Lineas, Bloques),
        maplist(bloque_a_tablero, Bloques, Tableros)
    ;   Tableros = []
    ).

% Una linea de comentario cuenta como linea en blanco.
quitar_comentario(Linea, "") :-
    sub_string(Linea, 0, 1, _, "#"),
    !.
quitar_comentario(Linea, Linea).

% Los bloques son los grupos de lineas separados por lineas en blanco.
bloques(Lineas, Bloques) :-
    saltar_vacias(Lineas, Lineas1),
    (   Lineas1 == []
    ->  Bloques = []
    ;   tomar_bloque(Lineas1, Bloque, Resto),
        Bloques = [Bloque | Mas],
        bloques(Resto, Mas)
    ).

saltar_vacias([Linea | Resto], Sin) :-
    Linea == "",
    !,
    saltar_vacias(Resto, Sin).
saltar_vacias(Lineas, Lineas).

tomar_bloque([Linea | Resto], [Linea | Bloque], Sobra) :-
    Linea \== "",
    !,
    tomar_bloque(Resto, Bloque, Sobra).
tomar_bloque(Sobra, [], Sobra).

bloque_a_tablero([NombreTexto | FilasTexto], tablero(Nombre, Filas)) :-
    string_lower(NombreTexto, Minusculas),
    atom_string(Nombre, Minusculas),
    maplist(fila_a_celdas, FilasTexto, Filas).

fila_a_celdas(Texto, Celdas) :-
    string_chars(Texto, Caracteres),
    exclude(es_espacio, Caracteres, Utiles),
    maplist(celda_de_caracter, Utiles, Celdas).

es_espacio(' ').
es_espacio('\t').

celda_de_caracter(Caracter, Numero) :-
    char_type(Caracter, digit(Numero)),
    !.
celda_de_caracter(Caracter, Celda) :-
    downcase_atom(Caracter, Celda).

% ----------------------------------------------------------------------
%  Validacion: lista de errores (vacia = tablero valido)
% ----------------------------------------------------------------------
validar_tablero(Filas, Errores) :-
    findall(E, error_tablero(Filas, E), Errores).

forma_valida(Filas) :-
    Filas \== [],
    forall(member(Fila, Filas), Fila \== []).

error_tablero(Filas, 'El tablero esta vacio o mal formado.') :-
    \+ forma_valida(Filas).
error_tablero(Filas, 'Todas las filas deben tener el mismo numero de casillas.') :-
    forma_valida(Filas),
    Filas = [Primera | _],
    length(Primera, N),
    member(Fila, Filas),
    length(Fila, M),
    M =\= N,
    !.
error_tablero(Filas, Mensaje) :-
    forma_valida(Filas),
    lado_maximo(Max),
    Filas = [Primera | _],
    length(Filas, NumFilas),
    length(Primera, NumColumnas),
    (   NumFilas > Max ; NumColumnas > Max ),
    !,
    format(atom(Mensaje), 'El tablero no puede superar ~wx~w casillas.', [Max, Max]).
error_tablero(Filas, 'Solo se permiten numeros 0-8, x (mina) y o (vacia).') :-
    forma_valida(Filas),
    member(Fila, Filas),
    member(S, Fila),
    \+ simbolo_valido(S),
    !.
error_tablero(Filas, 'Debe haber al menos una mina (x).') :-
    forma_valida(Filas),
    \+ ( member(Fila, Filas), member(S, Fila), es_mina(S) ).
error_tablero(Filas, 'Debe haber al menos una casilla sin mina.') :-
    forma_valida(Filas),
    \+ ( member(Fila, Filas), member(S, Fila), \+ es_mina(S) ).
error_tablero(Filas, Mensaje) :-
    forma_valida(Filas),
    findall(F0-C0,
            ( nth1(F0, Filas, Fila0), nth1(C0, Fila0, S0), es_mina(S0) ),
            Minas),
    nth1(F, Filas, Fila),
    nth1(C, Fila, N),
    integer(N),
    minas_vecinas(Minas, F, C, M),
    M =\= N,
    !,
    format(atom(Mensaje),
           'La casilla (~w,~w) dice ~w pero tiene ~w mina(s) a su alrededor.',
           [F, C, N, M]).

simbolo_valido(S) :-
    (   integer(S)
    ->  S >= 0, S =< 8
    ;   memberchk(S, [x, b, o])
    ).

% minas_vecinas(+Minas, +F, +C, -N): minas en las 8 casillas alrededor de (F,C).
minas_vecinas(Minas, F, C, N) :-
    findall(x,
            (   member(DF, [-1, 0, 1]),
                member(DC, [-1, 0, 1]),
                \+ ( DF =:= 0, DC =:= 0 ),
                F2 is F + DF,
                C2 is C + DC,
                memberchk(F2-C2, Minas)
            ),
            Lista),
    length(Lista, N).

% ----------------------------------------------------------------------
%  Guardar un tablero al final del archivo
% ----------------------------------------------------------------------
guardar_tablero(Archivo, Nombre, Filas) :-
    setup_call_cleanup(
        open(Archivo, append, Salida),
        (   nl(Salida),
            nl(Salida),
            writeln(Salida, Nombre),
            escribir_tablero(Salida, Filas)
        ),
        close(Salida)).

escribir_tablero(Salida, Filas) :-
    forall(member(Fila, Filas),
           (   atomic_list_concat(Fila, ' ', Linea),
               writeln(Salida, Linea)
           )).

% nombre_libre(+Tableros, -Nombre): generado_1, generado_2, ... sin repetir.
nombre_libre(Tableros, Nombre) :-
    findall(N, member(tablero(N, _), Tableros), Nombres),
    siguiente_nombre(Nombres, 1, Nombre).

siguiente_nombre(Nombres, K, Nombre) :-
    atom_concat(generado_, K, Candidato),
    (   memberchk(Candidato, Nombres)
    ->  K2 is K + 1,
        siguiente_nombre(Nombres, K2, Nombre)
    ;   Nombre = Candidato
    ).

% repetido(+Tableros, +Mundo): ya hay un tablero guardado con esas mismas minas.
% Mundo es una lista de filas con x / o.
repetido(Tableros, Mundo) :-
    member(tablero(_, Filas), Tableros),
    maplist(fila_a_xo, Filas, Layout),
    Layout == Mundo,
    !.

fila_a_xo(Fila, FilaXO) :-
    maplist(a_xo, Fila, FilaXO).

a_xo(S, R) :-
    (   es_mina(S)
    ->  R = x
    ;   R = o
    ).

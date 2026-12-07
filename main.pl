% ======================================================================
%  MAIN: menu del solucionador logico de Buscaminas
% ======================================================================
%  Uso (desde la carpeta del proyecto):   swipl main.pl
%                                         ?- menu.
%
%  Menu de dos opciones: generar un tablero (filas, columnas y dificultad opcional)
%  y resolver un tablero del archivo por su nombre. La entrada se lee por lineas:
%  se escribe el valor y Enter (sin punto final).
%  Al resolver se puede dar la primera jugada (fila columna) o pulsar Enter para que
%  el programa busque una (siempre un 0).

:- use_module(tablero, [mostrar_tablero/0]).
:- use_module(mundo, [cargar_mundo/1, abrir/2, ceros/1, reiniciar_tablero/0]).
:- use_module(solver, [resolver/0]).
:- use_module(jugada).
:- use_module(validacion).
:- use_module(generador).

archivo_tableros('tableros.txt').

menu :-
    nl,
    writeln('=== SOLUCIONADOR LOGICO DE BUSCAMINAS ==='),
    writeln('1. Generar un tablero (nuevo, se guarda en el archivo)'),
    writeln('2. Resolver un tablero del archivo'),
    writeln('0. Salir'),
    write('Opcion: '),
    flush_output,
    leer_linea(Opcion),
    (   Opcion == "0"
    ->  writeln('Hasta luego.')
    ;   (   accion(Opcion)
        ->  true
        ;   writeln('No se pudo completar la accion (revisa lo que escribiste).')
        ),
        menu
    ).

% leer_linea(-Texto): una linea escrita por el usuario, sin espacios sobrantes.
leer_linea(Texto) :-
    read_line_to_string(user_input, Linea),
    (   Linea == end_of_file
    ->  Texto = "0"
    ;   normalize_space(string(Texto), Linea)
    ).

leer_entero(Mensaje, N) :-
    write(Mensaje),
    flush_output,
    leer_linea(Texto),
    catch(number_string(N, Texto), _, fail),
    integer(N).

% ----------------------------------------------------------------------
%  Opcion 1: generar
% ----------------------------------------------------------------------
accion("1") :-
    leer_entero('Numero de filas: ', NumFilas),
    leer_entero('Numero de columnas: ', NumColumnas),
    leer_nivel(Nivel),
    (   dimensiones_validas(NumFilas, NumColumnas)
    ->  generar_y_guardar(NumFilas, NumColumnas, Nivel)
    ;   lado_maximo(Max),
        format('Cada dimension debe estar entre 4 y ~w.~n', [Max])
    ).

% ----------------------------------------------------------------------
%  Opcion 2: resolver un tablero del archivo
% ----------------------------------------------------------------------
accion("2") :-
    archivo_tableros(Archivo),
    leer_tableros(Archivo, Tableros),
    (   Tableros == []
    ->  format('No hay tableros en ~w.~n', [Archivo])
    ;   findall(N, member(tablero(N, _), Tableros), Nombres),
        atomic_list_concat(Nombres, ', ', Lista),
        format('Tableros disponibles: ~w~n', [Lista]),
        write('Nombre del tablero: '),
        flush_output,
        leer_linea(Texto),
        string_lower(Texto, Minusculas),
        atom_string(Nombre, Minusculas),
        (   member(tablero(Nombre, Filas), Tableros)
        ->  resolver_tablero(Filas)
        ;   writeln('No existe un tablero con ese nombre.')
        )
    ).

% resolver_tablero(+Filas): valida, elige la primera jugada y resuelve.
resolver_tablero(Filas) :-
    validar_tablero(Filas, Errores),
    (   Errores == []
    ->  cargar_mundo(Filas),
        (   elegir_jugada(F-C)
        ->  jugar(F, C)
        ;   true
        )
    ;   writeln('El tablero no es valido:'),
        forall(member(E, Errores), format('  - ~w~n', [E]))
    ).

% elegir_jugada(-Jugada): la que escribe el usuario o, con Enter, la que busca el
% programa. Si no hay jugada posible, explica por que y falla.
elegir_jugada(Jugada) :-
    write('Primera jugada (fila columna), o Enter para que el programa la busque: '),
    flush_output,
    leer_linea(Texto),
    (   Texto == ""
    ->  buscar_automatica(Jugada)
    ;   jugada_escrita(Texto, Jugada)
    ).

jugada_escrita(Texto, F-C) :-
    split_string(Texto, " ,;", "", Partes0),
    exclude(==(""), Partes0, Partes),
    (   Partes = [TextoF, TextoC],
        catch(( number_string(F, TextoF), number_string(C, TextoC) ), _, fail),
        integer(F),
        integer(C)
    ->  (   error_jugada(F, C, Mensaje)
        ->  writeln(Mensaje),
            fail
        ;   true
        )
    ;   writeln('Escribe la fila y la columna separadas por un espacio.'),
        fail
    ).

buscar_automatica(F-C) :-
    ceros(Ceros),
    length(Ceros, N),
    (   Ceros == []
    ->  writeln('El tablero no tiene ningun 0: no se puede resolver.'),
        fail
    ;   format('Buscando una primera jugada entre ~w casilla(s) con 0...~n', [N]),
        (   buscar_jugada(_, F-C)
        ->  format('Primera jugada encontrada: (~w,~w)~n', [F, C])
        ;   writeln('Ninguna casilla con 0 permite resolver el tablero solo con logica: no se puede resolver.'),
            fail
        )
    ).

% jugar(+F, +C): abre la primera jugada y resuelve mostrando todos los pasos.
jugar(F, C) :-
    reiniciar_tablero,
    abrir(F, C),
    format('Tablero despues de la primera jugada (~w,~w):~n', [F, C]),
    mostrar_tablero,
    nl,
    resolver.

% leer_nivel(-Nivel): facil, medio o dificil; con Enter queda sin valor (cualquiera).
leer_nivel(Nivel) :-
    write('Dificultad (facil, medio, dificil) o Enter para cualquiera: '),
    flush_output,
    leer_linea(Texto),
    string_lower(Texto, Minusculas),
    atom_string(Atomo, Minusculas),
    (   Texto == ""
    ->  true
    ;   memberchk(Atomo, [facil, medio, dificil])
    ->  Nivel = Atomo
    ;   writeln('Dificultad no valida.'),
        fail
    ).

% generar_y_guardar(+Filas, +Columnas, ?Nivel): genera, guarda y muestra el tablero.
generar_y_guardar(NumFilas, NumColumnas, Nivel) :-
    archivo_tableros(Archivo),
    leer_tableros(Archivo, Existentes),
    writeln('Generando tablero...'),
    generar(NumFilas, NumColumnas, Nivel, Existentes, Filas),
    nombre_libre(Existentes, Nombre),
    guardar_tablero(Archivo, Nombre, Filas),
    format('Tablero ~w (~wx~w) guardado en ~w:~n', [Nombre, NumFilas, NumColumnas, Archivo]),
    escribir_tablero(user_output, Filas),
    format('Dificultad con la primera jugada que lo resuelve: ~w~n', [Nivel]),
    format('Para resolverlo elige la opcion 2 y escribe: ~w~n', [Nombre]).

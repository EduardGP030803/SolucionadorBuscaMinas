% ======================================================================
%  SOLVER: juega por rondas, explica cada deduccion y mide la dificultad
% ======================================================================
%  Cada ronda: pide deducciones a reglas.pl, las aplica (banderas / casillas
%  seguras), abre las seguras con abrir/2 y muestra el tablero. Termina cuando
%  ya no hay deducciones. Del mundo real solo importa abrir/2 (no puede hacer trampa).

:- module(solver, [
    resolver/0,
    analizar/3,
    nivel_de/2
]).

:- use_module(tablero).
:- use_module(reglas).
:- use_module(mundo, [abrir/2]).

:- dynamic historial/4.     % historial(Ronda, Tipo, F-C, Regla)

% ----------------------------------------------------------------------
%  Dificultad: puntos por ronda segun la regla usada (se pueden ajustar).
%  Facil = 0 puntos, medio = 1 a 8, dificil = 9 o mas.
% ----------------------------------------------------------------------
peso_regla(regla1, 0).
peso_regla(regla2, 0).
peso_regla(regla3, 3).
peso_regla(regla4, 3).
peso_regla(regla5, 6).

nivel_de(Puntaje, Nivel) :-
    (   Puntaje =:= 0
    ->  Nivel = facil
    ;   Puntaje < 9
    ->  Nivel = medio
    ;   Nivel = dificil
    ).

% Cada ronda usa una sola regla: se cuenta una vez por ronda.
puntaje_dificultad(Puntaje) :-
    findall(R-Regla, historial(R, _, _, Regla), Pares0),
    sort(Pares0, Pares),
    findall(P, ( member(_-Regla, Pares), peso_regla(Regla, P) ), Pesos),
    sum_list(Pesos, Puntaje).

% ----------------------------------------------------------------------
%  Resolver con explicacion / analizar en silencio
% ----------------------------------------------------------------------
resolver :-
    retractall(historial(_, _, _, _)),
    ciclo(1, Rondas),
    mostrar_resultado(Rondas).

% analizar(-Estado, -Rondas, -Puntaje): igual que resolver pero sin imprimir.
% Estado = resuelto | atascado. Lo usa el generador.
analizar(Estado, Rondas, Puntaje) :-
    retractall(historial(_, _, _, _)),
    with_output_to(string(_), ciclo(1, Rondas)),
    estado_final(Estado, _),
    puntaje_dificultad(Puntaje).

estado_final(Estado, Pendientes) :-
    findall(F-C, cubierta(F, C), Pendientes0),
    sort(Pendientes0, Pendientes),
    (   Pendientes == []
    ->  Estado = resuelto
    ;   Estado = atascado
    ).

% ciclo(+N, -Rondas): repite rondas hasta que no haya deducciones.
ciclo(N, Rondas) :-
    deducir(Deducciones),
    (   Deducciones == []
    ->  Rondas is N - 1
    ;   ejecutar_ronda(N, Deducciones),
        N2 is N + 1,
        ciclo(N2, Rondas)
    ).

ejecutar_ronda(N, Deducciones) :-
    format('--- Ronda ~w ---~n', [N]),
    forall(member(D, Deducciones), aplicar_deduccion(N, D)),
    forall(member(deduccion(segura, F-C, _, _), Deducciones), abrir_segura(F, C)),
    nl,
    mostrar_tablero,
    nl.

aplicar_deduccion(Ronda, deduccion(Tipo, F-C, Regla, Texto)) :-
    format('  [~w] ~w~n', [Regla, Texto]),
    anotar(Tipo, F, C),
    assertz(historial(Ronda, Tipo, F-C, Regla)).

anotar(segura, F, C) :-
    marcar_segura(F, C).
anotar(mina, F, C) :-
    marcar_mina(F, C),
    format('      -> pongo bandera en (~w,~w)~n', [F, C]).

abrir_segura(F, C) :-
    (   numero(F, C, _)
    ->  format('  (~w,~w) ya estaba abierta por una expansion de ceros~n', [F, C])
    ;   abrir(F, C),
        numero(F, C, N),
        format('  Abro (~w,~w): aparece un ~w~n', [F, C, N]),
        (   N =:= 0
        ->  writeln('      es un 0: se abren sus vecinas automaticamente')
        ;   true
        )
    ).

% ----------------------------------------------------------------------
%  Resultado final
% ----------------------------------------------------------------------
mostrar_resultado(Rondas) :-
    estado_final(Estado, Pendientes),
    puntaje_dificultad(Puntaje),
    nivel_de(Puntaje, Nivel),
    total_minas(Total),
    findall(x, bandera(_, _), Banderas),
    length(Banderas, NumBanderas),
    writeln('=== RESULTADO ==='),
    (   Estado == resuelto
    ->  writeln('RESUELTO: todas las casillas quedaron deducidas.')
    ;   texto_casillas(Pendientes, Texto),
        writeln('SIN SOLUCION LOGICA con las reglas actuales.'),
        format('Casillas que no se pueden decidir: ~w~n', [Texto]),
        Restantes is Total - NumBanderas,
        format('Quedan ~w mina(s) por encontrar entre esas casillas.~n', [Restantes])
    ),
    format('Rondas: ~w~n', [Rondas]),
    format('Minas marcadas: ~w de ~w~n', [NumBanderas, Total]),
    format('Dificultad: ~w (puntaje ~w)~n', [Nivel, Puntaje]),
    mostrar_uso_reglas.

mostrar_uso_reglas :-
    writeln('Deducciones por regla:'),
    forall(member(Regla, [regla1, regla2, regla3, regla4, regla5]),
           (   findall(x, historial(_, _, _, Regla), Lista),
               length(Lista, N),
               format('  ~w: ~w~n', [Regla, N])
           )).

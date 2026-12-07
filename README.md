# Solucionador lógico de Buscaminas en Prolog

Resuelve tableros de Buscaminas **solo con lógica** (sin adivinar ni usar probabilidades),
explica cada deducción, calcula la dificultad del tablero y genera tableros nuevos
con solución lógica garantizada.

## Cómo ejecutarlo

Requiere SWI-Prolog. Desde la carpeta del proyecto:

```
swipl main.pl
?- menu.
```

El menú se maneja escribiendo el valor y pulsando Enter (sin punto final):

1. **Generar un tablero:** se indican filas y columnas (de 4 a 30) y, si se quiere, una
   dificultad (`facil`, `medio` o `dificil`; con Enter, cualquiera). El programa decide cuántas
   minas poner (12 %, 15 % o 17 % de las casillas según la dificultad; 15 % si no se pide),
   lo muestra y lo guarda en `tableros.txt` con un nombre automático (`generado_1`, ...).
2. **Resolver un tablero del archivo:** se escribe el nombre de un tablero de `tableros.txt`
   (sirve igual si lo generó el programa o lo escribiste tú). El programa lo valida y pregunta
   por la primera jugada:
   - **Si escribes una jugada** (`fila columna`), la abre, resuelve mostrando todos los pasos y
     dice si pudo o no. La primera jugada siempre debe ser una casilla con 0.
   - **Si pulsas Enter**, el programa busca la jugada: prueba cada 0 en silencio hasta encontrar
     uno con el que el tablero se resuelva por completo. Muestra solo la jugada encontrada y
     luego la resolución paso a paso. Si no hay ningún 0, o ninguno permite resolverlo, indica
     que no se puede resolver (sin mostrar los intentos).

## Archivo de tableros (`tableros.txt`)

- Una línea con el nombre del tablero y debajo una línea por cada fila.
- Casillas: número 0-8, `x` (mina; también vale `b`) u `o` (vacía, sin número);
  pueden ir separadas por espacios o juntas.
- Una línea en blanco entre un tablero y el siguiente; las líneas que empiezan con `#` se ignoran.
- Cada tablero es el tablero **terminado** (como queda al final de una partida). Solo cuentan
  las posiciones de las minas: los números se recalculan, y si un número escrito no coincide
  con las minas de alrededor, el tablero se rechaza indicando la casilla.
- Se aceptan tableros rectangulares de hasta 30x30.

## Estructura

| Archivo | Responsabilidad |
|---|---|
| `main.pl` | Menú |
| `tablero.pl` | Tablero **visible**: lo único que ve el solver |
| `mundo.pl` | Tablero **real** (minas), apertura de casillas y lista de casillas con 0 |
| `jugada.pl` | Validación de la primera jugada y búsqueda automática de una que resuelva |
| `reglas.pl` | Las 5 reglas de deducción; solo razonan, no modifican nada |
| `solver.pl` | Juega por rondas, explica, mide la dificultad |
| `validacion.pl` | Lee, valida y guarda los tableros del archivo |
| `generador.pl` | Crea tableros aleatorios resolubles y no repetidos |
| `tableros.txt` | Tableros de ejemplo; aqui se guardan tambien los que genera el programa |

## Cómo funciona

- **Dos tableros:** el visible (números, tapadas, banderas) y el real (minas). El solver solo
  importa `abrir/2` del mundo real, así que no puede hacer trampa.
- **Primera jugada:** siempre es una casilla con 0 (sin mina y sin minas alrededor). Al abrir
  un 0 se abren automáticamente sus vecinas. Los 0 de una misma zona abren lo mismo, así que al
  buscar la jugada se saltan los que un intento fallido ya abrió.
- **Rondas:** en cada ronda se prueban las reglas de la más simple a la más fuerte y se aplican
  las deducciones de la primera que encuentre algo:
  1. un número sin minas pendientes → sus vecinas tapadas son seguras;
  2. minas pendientes = casillas tapadas → todas son mina;
  3. subconjuntos entre dos números vecinos;
  4. conteo con el total de minas (las minas restantes se calculan como total menos banderas);
  5. frontera completa **y total de minas** con CLP(FD): una casilla es mina (o segura) si no
     existe ninguna configuración válida —que cumpla todos los números y las minas que faltan—
     en la que sea lo contrario. También decide las casillas tapadas que ningún número toca.
- **Fin:** cuando ya no hay deducciones. Si quedan casillas, se indica que no hay solución lógica.
- **Dificultad:** cada ronda suma puntos según la regla usada (reglas 1 y 2: 0; reglas 3 y 4: 3;
  regla 5: 6). 0 puntos = fácil, 1 a 8 = medio, 9 o más = difícil. Los pesos y umbrales están
  al inicio de `solver.pl`.
- **Generador:** coloca las minas al azar y solo acepta los candidatos para los que existe una
  primera jugada (un 0) con la que se resuelven por completo y que no están ya en el archivo.

## Limitaciones

- La regla 5 solo se aplica si la frontera tiene 50 casillas o menos.
- Si al final solo se puede adivinar (por ejemplo, una mina que puede estar en dos casillas
  idénticas para todos los números), el programa lo indica y dice cuántas minas quedan.
- Los tableros muy grandes (cerca de 30x30) tardan más en generarse y resolverse.

## Uso de IA
- La IA fue tomada en cuenta para comentarios y explicaciones bien estructuradas, para la generacion de tableros automaticos y revisones exaustivas para afilar el proyecto lo mejor posible.
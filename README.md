# Logística espacial en Factorio 2.1 Space Age

Diseño de la logística entre Nauvis, Vulcanus, Fulgora y Gleba, sin mods, basado en los blueprints de Nilaus para 2.1. Incluye los blueprints modificados y las pruebas hechas dentro del juego.

Página: https://lujoselu98.github.io/factorio-logistica-espacial/

Ruta a la victoria (pasos para ganar desde la partida del 6 de diciembre de 2026): https://lujoselu98.github.io/factorio-logistica-espacial/victoria/

## Qué hay aquí

| Carpeta | Contenido |
|---|---|
| `docs/` | La página (GitHub Pages), los iconos y los blueprints en `docs/bp/` |
| `docs/victoria/` | La página Ruta a la victoria |
| `pruebas/mods/` | Mod de pruebas para Factorio 2.1.25 y 2.1.26: escenarios `t1` a `t9` |
| `pruebas/mods-save/` | Mods que leen o prueban una copia de una partida con `--benchmark`, sin guardarla |
| `pruebas/resultados/` | Salida de cada prueba |
| `informe-inicial.md` | Informe de investigación previo a las pruebas. La página lo sustituye donde difieren |

## Blueprints

- `docs/bp/cambios-sobre-nilaus.txt`: libro con los 12 blueprints modificados (naves, acopio y Landing Blocks).
- `docs/bp/fulgora-start-velocidad-3.txt`: libro Fulgora Start con velocidad 3.
- `docs/bp/nave-victoria.txt`: Victory Ship de Nilaus con arranque solo (8 paneles solares, 10 barriles de fluorocetona pedidos para la ensambladora que los vacía, grupo de celdas de fusión activado) y objetivos de munición más bajos.
- Los demás archivos de `docs/bp/` son los mismos blueprints sueltos y los libros originales de Nilaus.

Al pegar una nave, sus grupos de peticiones llegan desactivados: actívalos en el hub.

## Resultados principales (10 horas de juego simuladas)

- Con un bloque de silos Science Rockets por ciencia, Vulcanus entrega 1000 frascos por minuto de cada ciencia; el techo de la nave es 1341. Sin productividad de piezas de cohete llega lo mismo (`t7_7bloques_ilimitada_real.txt`).
- La ciencia agrícola llega a unos 320 por minuto con 1000 por viaje, y hasta 1166 con 4000.
- Una plataforma Space Science v2 da 250 por minuto. Con todo lo demás a tope, es lo primero que se queda corto: hacen falta 3 plataformas para 3 Biolab Blocks y 4 para 5. En rotación, con naves separadas: 3 bloques y 3 plataformas, 88 % del tiempo trabajando; 5 bloques y 4 plataformas, 86 % en 2.1.25 y 88 % en 2.1.26 (89 % con pedidos de ciencia a 8000).
- Un Biolab Block en calidad normal gasta unos 200 por minuto de cada ciencia con tecnologías de 60 s, con la velocidad de investigación al máximo (+250 %). Sin esa investigación gastaría unos 58. Sin productividad de laboratorio gasta lo mismo (`t7_biolab_3bloques_*_real.txt`).
- Hay una nave de ciencia para Gleba y otra para Fulgora. Con una sola nave para los dos y laboratorios a 1000 por minuto llegaron unos 420 de cada ciencia; con dos naves, 805. Los dos blueprints se importan y se construyen enteros (`t3_nave_ciencia_gleba.txt`, `t3_nave_ciencia_fulgora.txt`).
- Ninguna nave perdió piezas con asteroides y munición reales.

## Cómo repetir las pruebas

Hace falta Factorio 2.1.25 o 2.1.26 con Space Age (las pruebas del 6 de diciembre de 2026 son de 2.1.26). Las pruebas usan una carpeta de datos aparte y no tocan tus partidas.

1. Copia `pruebas/cfg-ejemplo.ini` y pon en `write-data` una carpeta vacía.
2. Lanza un escenario sin ventana:

```sh
factorio --config cfg.ini --mod-directory pruebas/mods \
  --test-scenario bptest/t7 --test-arg 1000gfbio3rp \
  --test-ticks 2160200 --disable-audio
```

3. El resultado queda en `script-output/` dentro de la carpeta de `write-data`.

Diez horas de juego (2 160 000 ticks) tardan de 20 a 27 minutos, y más si corren varias pruebas a la vez.

### Opciones del escenario `t7`

Se combinan en `--test-arg`, pegadas:

| Texto | Efecto |
|---|---|
| `1000` al principio | Cada planeta produce como máximo 1000 de cada ciencia por minuto. Sin número, producción sin límite |
| `bio`, `bio2`, `bio3` | Uno, dos o tres Biolab Blocks en Nauvis, con investigación infinita en rotación |
| `rp` | Solo productividad de investigación; el script da la ciencia criogénica y la de prometio |
| `tech` | 100 laboratorios normales que gastan hasta 1000 por minuto, en lugar de biolaboratorios |
| `split` | Una nave de ciencia para Gleba y otra para Fulgora. El script separa la nave compartida, con los mismos pedidos e interrupciones que los blueprints de las dos naves |
| `ss2` a `ss4` | Número de plataformas Space Science v2 |
| `a4` | Sube la ciencia agrícola a 4000 en la nave (los blueprints actuales ya la llevan) |
| `p4` | Sube la ciencia agrícola a 4000 en la plataforma de aterrizaje de Nauvis (los blueprints actuales ya la llevan) |
| `gf` | Cuenta las llegadas de la nave de ciencia a cada planeta |
| `freespace` | El script da la ciencia espacial a los laboratorios, sin plataformas |
| `labs` | Laboratorios que gastan todas las ciencias a la vez (modelo antiguo) |
| `diag`, `snap` | Salida extra para buscar fallos |
| `real` | Quita la productividad de laboratorio y de piezas de cohete que da la investigación completa |
| `bio4`, `bio5` | Cuatro o cinco Biolab Blocks; los bloques 4 y 5 van a la izquierda, con más robopuertos |
| `u1` a `u15` | Cada ciencia llega como máximo a lo que da una partida real en cada paso del plan (tabla `UCAP` en `control.lua`). `u1` a `u7` salen del save del 3 de diciembre; `u8` a `u15`, del save del 6 de diciembre: `u8` es lo que llegó a Nauvis en una simulación de ese save con la ciencia retirada en Nauvis |
| `b8` | Sube a 8000 los pedidos de ciencia de la plataforma de aterrizaje de Nauvis y de la nave de ciencia de Vulcanus |

Con Biolab Blocks, la salida dice además por qué paran los laboratorios, cuántos segundos faltó cada ciencia en la plataforma de aterrizaje de Nauvis y, cada 10 minutos (`LABNET`), qué biolaboratorios están en la red de robots de la plataforma.

Los resultados `t7_save1206_*` son los pasos del plan de la página, medidos con lo que da la partida del 6 de diciembre de 2026 (Factorio 2.1.26): hoy (36 % del tiempo trabajando), ciencia azul a 600 (54 %), las otras básicas a 600 (75 %), metalúrgica a 600 (83 %), agrícola a 600 (87 %), tercera plataforma (87 %), estado final con 5 Biolab Blocks y 1000 de todo (88 %) y pedidos de ciencia a 8000 (89 %). Los `t7_save1206_x_*` y los que no llevan número comparan otros órdenes. Los `t7_orden_*` son el plan anterior, con el save del 3 de diciembre. Con Fulgora como el 6 de diciembre (electromagnética a 240), el estado final se queda en el 83 % (`t7_save1206_x_final_5bloques_fulgora_hoy.txt`).

### Escenario `t9`: viaje al borde del sistema solar

Una nave empieza en la órbita de Nauvis y sigue el horario Nauvis → Gleba → Aquilo → borde del sistema solar, con asteroides reales y la investigación de armas de la partida del 6 de diciembre de 2026 (`t9/research.lua`). La salida dice cuándo se cumple la condición de victoria del juego (`core/lualib/space-finish-script.lua`: el último sitio visitado por una nave es el borde) o cuándo se destruye la nave.

| Texto | Efecto |
|---|---|
| `victory` | Victory Ship del libro Spaceships de Nilaus |
| `victoria` | Victory Ship de la página Ruta a la victoria (`docs/bp/nave-victoria.txt`) |
| `corvette` | La nave «aquilo» de la partida, exportada como blueprint, con su munición y su hub; horario Nauvis → Aquilo → borde |
| `solar` | Con `victory`: pone 8 paneles solares a la izquierda y mete barriles de fluorocetona en la ensambladora que los vacía, como haría el jugador |
| `lowN` | Divide entre N los objetivos de munición del combinador constante de la nave |
| `huge` | Las torretas de cohetes disparan también a lo que no está en su lista |
| `gleba` | Sale de Nauvis sin esperar munición y la espera en Gleba |
| `sN` | Espera N × 10 s más en Aquilo, para otra suerte con los asteroides |
| `dbg` | Salida extra |

Ejemplo: `--test-scenario bptest/t9 --test-arg victorialow3 --test-ticks 1400000`.

Resultados (`pruebas/resultados/t9_*`): la nave «aquilo» de la partida se destruye entre Aquilo y el borde (`t9_nave_aquilo_*`). La Victory Ship llega sin perder nada con los objetivos de munición de Nilaus y con los divididos entre 2, 3 y 5; con los divididos entre 10 llega, pero en una de tres pruebas pierde torretas; con los divididos entre 100 se destruye. Los `t9_victoria_objetivos_entreN` usan el blueprint de la página con los objetivos de Nilaus (clave `victorianilaus` en `t9/bp.lua`) y `lowN`; los `t9_victoria_pagina_*` usan el blueprint publicado, que ya lleva los objetivos divididos entre 5.

Los mods de `pruebas/mods-save/` se cargan con `--benchmark <partida> --benchmark-ticks N` y nunca guardan la partida: `savefin` lee el estado del final del juego y exporta las naves de Aquilo como blueprints; `savevic` aplica los pasos de la página a una copia de la partida y cuenta el tiempo hasta la victoria (`pruebas/resultados/savevic_*.txt`). Variantes, en `VARIANT` y `CRYO_OFF` de su `control.lua`: `A` también quita la pausa a «Aquilo 2» (se destruye); `B` y `C` solo hacen las piezas (C con más superconductor); `D` además construye la nave en Nauvis con piezas por la plataforma de aterrizaje (con los módulos de calidad en la máquina de torretas, la nave espera para siempre la sexta torreta normal); `E` pasa las piezas de nave a nave en la órbita; `G` quita los módulos de calidad (sin parar la ciencia criogénica, Aquilo se queda sin electricidad hacia el minuto 60; parándola hasta tener las piezas, victoria en el minuto 156); `H` es la página tal cual, con la ciencia criogénica parada hasta la victoria. `savevic_H2_calidad_y_pilas.txt` repite `H` con el blueprint publicado en `vic_bp.lua` y las líneas `VICDIAG`: los 158 módulos puestos, 10 recolectores poco comunes y el resto normal, 6 celdas de fusión gastadas y victoria en el mismo minuto 156. `probeq` lee el stock de Nauvis y Aquilo por calidad y las máquinas que hacen cada pieza de la nave (`probeq_stock_por_calidad.txt`).

Los resultados `t7_naves_separadas_4espacial_*` y `t7_productividad_investigacion_espacial_sin_limite` salieron de una versión anterior del escenario, en la que `split` también daba la ciencia espacial gratis. Hoy eso se pide con `freespace`.

### Qué no simulan las pruebas

- Las fábricas de cada planeta: son cofres y cintas que rellena el script. El script también pone los ingredientes de las piezas en los silos.
- Las cuatro plataformas de aterrizaje: el script les quita cada minuto el 20 % de lo que no es ciencia.
- La Ammo Factory y el grupo Resupply v2: ninguna prueba los monta; cada nave usa la munición que fabrica ella misma.
- La investigación: el script la hace toda al empezar. Eso da +250 % de velocidad de investigación, +10 % de productividad de laboratorio y +10 % de productividad de piezas de cohete; las dos últimas son de Aquilo. Con `real` el script quita esas dos, como en una partida sin Aquilo.
- Aquilo y la nave de prometio.
- El destino real de la cinta de retorno de los silos de ciencia agrícola: en la prueba vuelve a los silos y el script retira los desechos.

## Créditos

- Cascos de las naves, Landing Blocks, bloques de silos y Biolab Block: [Nilaus](https://www.patreon.com/Nilaus), blueprints de Factorio 2.1 para sus mecenas.
- Iconos: [wiki de Factorio](https://wiki.factorio.com), © Wube Software.
- Recetas y datos del juego: [wube/factorio-data](https://github.com/wube/factorio-data).

# Logística espacial en Factorio 2.1 Space Age

Diseño de la logística entre Nauvis, Vulcanus, Fulgora y Gleba, sin mods, basado en los blueprints de Nilaus para 2.1. Incluye los blueprints modificados y las pruebas hechas dentro del juego.

Página: https://lujoselu98.github.io/factorio-logistica-espacial/

## Qué hay aquí

| Carpeta | Contenido |
|---|---|
| `docs/` | La página (GitHub Pages), los iconos y los blueprints en `docs/bp/` |
| `pruebas/mods/` | Mod de pruebas para Factorio 2.1.25 y 2.1.26: escenarios `t1` a `t8` |
| `pruebas/resultados/` | Salida de cada prueba |
| `informe-inicial.md` | Informe de investigación previo a las pruebas. La página lo sustituye donde difieren |

## Blueprints

- `docs/bp/cambios-sobre-nilaus.txt`: libro con los 12 blueprints modificados (naves, acopio y Landing Blocks).
- `docs/bp/fulgora-start-velocidad-3.txt`: libro Fulgora Start con velocidad 3.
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

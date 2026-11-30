# Logística espacial en Factorio 2.1 Space Age

Diseño de la logística entre Nauvis, Vulcanus, Fulgora y Gleba, sin mods, basado en los blueprints de Nilaus para 2.1. Incluye los blueprints modificados y las pruebas hechas dentro del juego.

Página: https://lujoselu98.github.io/factorio-logistica-espacial/

## Qué hay aquí

| Carpeta | Contenido |
|---|---|
| `docs/` | La página (GitHub Pages), los iconos y los blueprints en `docs/bp/` |
| `pruebas/mods/` | Mod de pruebas para Factorio 2.1.25: escenarios `t1` a `t8` |
| `pruebas/resultados/` | Salida de cada prueba |
| `informe-inicial.md` | Informe de investigación previo a las pruebas. La página lo sustituye donde difieren |

## Blueprints

- `docs/bp/cambios-sobre-nilaus.txt`: libro con los 11 blueprints modificados (naves, acopio y Landing Blocks).
- `docs/bp/fulgora-start-velocidad-3.txt`: libro Fulgora Start con velocidad 3.
- Los demás archivos de `docs/bp/` son los mismos blueprints sueltos y los libros originales de Nilaus.

Al pegar una nave, sus grupos de peticiones llegan desactivados: actívalos en el hub.

## Resultados principales (10 horas de juego simuladas)

- Con un bloque de silos Science Rockets por ciencia, Vulcanus entrega 1000 frascos por minuto de cada ciencia; el techo de la nave es 1341.
- La ciencia agrícola llega a unos 320 por minuto con 1000 por viaje, y hasta 1166 con 4000.
- Una plataforma Space Science v2 da 250 por minuto. Es lo primero que se queda corto: hace falta una por Biolab Block.
- Un Biolab Block en calidad normal gasta unos 200 por minuto de cada ciencia con tecnologías de 60 s.
- La nave compartida de Gleba y Fulgora atiende a los dos planetas con hasta tres Biolab Blocks.
- Ninguna nave perdió piezas con asteroides y munición reales.

## Cómo repetir las pruebas

Hace falta Factorio 2.1.25 con Space Age. Las pruebas usan una carpeta de datos aparte y no tocan tus partidas.

1. Copia `pruebas/cfg-ejemplo.ini` y pon en `write-data` una carpeta vacía.
2. Lanza un escenario sin ventana:

```sh
factorio --config cfg.ini --mod-directory pruebas/mods \
  --test-scenario bptest/t7 --test-arg 1000gfbio3rp \
  --test-ticks 2160200 --disable-audio
```

3. El resultado queda en `script-output/` dentro de la carpeta de `write-data`.

Diez horas de juego (2 160 000 ticks) tardan unos 20 minutos.

### Opciones del escenario `t7`

Se combinan en `--test-arg`, pegadas:

| Texto | Efecto |
|---|---|
| `1000` al principio | Cada planeta produce como máximo 1000 de cada ciencia por minuto. Sin número, producción sin límite |
| `bio`, `bio2`, `bio3` | Uno, dos o tres Biolab Blocks en Nauvis, con investigación infinita en rotación |
| `rp` | Solo productividad de investigación; el script da la ciencia criogénica y la de prometio |
| `tech` | 100 laboratorios normales que gastan hasta 1000 por minuto, en lugar de biolaboratorios |
| `split` | Una nave de ciencia para Gleba y otra para Fulgora |
| `ss2` a `ss4` | Número de plataformas Space Science v2 |
| `a4`, `p4` | Sube la ciencia agrícola a 4000 en la nave y en Nauvis (los blueprints actuales ya la llevan) |
| `gf` | Cuenta las llegadas de la nave de ciencia a cada planeta |

### Qué no simulan las pruebas

- Las fábricas de cada planeta: son cofres y cintas que rellena el script.
- Aquilo y la nave de prometio.
- El destino real de la cinta de retorno de los silos de ciencia agrícola: en la prueba vuelve a los silos y el script retira los desechos.

## Créditos

- Cascos de las naves, Landing Blocks, bloques de silos y Biolab Block: [Nilaus](https://www.patreon.com/Nilaus), blueprints de Factorio 2.1 para sus mecenas.
- Iconos: [wiki de Factorio](https://wiki.factorio.com), © Wube Software.
- Recetas y datos del juego: [wube/factorio-data](https://github.com/wube/factorio-data).

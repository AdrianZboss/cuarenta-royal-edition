# CUARENTA · Royal Edition | v0.3

Prototipo nativo de Godot 4.4+ para Windows, sin HTML ni navegador. No es un ejecutable independiente ya compilado. Está diseñado para jugar localmente contra IA.

## Abrir el juego
1. Descomprime todo el ZIP en una carpeta de Windows (no ejecutes desde el ZIP).
2. Ejecuta `JUGAR.cmd`. Si no encuentra Godot, solicita permiso para descargar el editor oficial 4.4.1 desde GitHub. También puedes descargar Godot 4 manualmente de https://godotengine.org/download/windows/ y dejar el ejecutable de Godot en la carpeta.
3. El lanzador importa los recursos y abre el proyecto en modo juego. El motor se guarda en `.engine` para siguientes ejecuciones. No se descarga nada sin confirmar. El lanzador usa PowerShell con una excepción de ejecución limitada al proceso actual, no modifica la política global.
4. Alternativa: abre Godot Project Manager, Importar > `project.godot`, y pulsa F6 (escena principal) o F5 (proyecto).

## Novedades v0.3 · Ritmo y academia
- Mantiene todos los naipes, mesa, sonidos y motor de reglas de v0.2 sin alteraciones de esos recursos.
- Academia (predeterminado): barajado visible, reparto carta a carta, reflexión de la IA, lanzamiento de 0,72 s, explicación de captura de ~3,35 s, resaltado de las cartas y recogida escalonada de ~0,94 s. El marcador se actualiza después de la recogida. Las duraciones son nominales, y una secuencia larga tarda algo más.
- Cinemático: tiempos intermedios; Competitivo: tiempos cortos. Pulsa **Ritmo** en la barra inferior durante tu turno estable para cambiar. El ritmo es independiente de FPS.
- **Pausar explicación** durante una explicación de Academia o Cinemático, y **Continuar explicación** para reanudar el tiempo restante. También se explica la jugada rival. El entrenador puede desactivarse.
- Las explicaciones usan la base real de cada captura: igualdad o suma, secuencia, caída, limpia, puntos y número de cartas. El cartón muestra el conteo de las dos pilas y la fórmula correspondiente. El conteo es visual numérico, no una animación individual de cada naipe del cartón.
- Botón **FPS**: cambia el límite de renderizado entre 60 y 120; el VSync, la pantalla y el equipo pueden limitar los FPS efectivos. No se garantiza ninguna tasa de fotogramas. Las pruebas de ejecución y rendimiento quedan pendientes.
- Si abres el menú durante una animación, se cancela la animación y al continuar se recupera el último turno humano guardado. No se guarda un movimiento parcial. Al empezar una partida nueva se reemplaza el guardado anterior.

## Controles
- Clic en un naipe de tu mano o teclas 1 a 5. La selección destaca las cartas de la captura.
- Escoge la captura a la derecha si hay varias; confirma con Jugar, Espacio o doble clic en la carta seleccionada.
- Pista táctica: recomienda sin jugar por ti. Entrenador: alterna las explicaciones.
- Reglas: guía dentro del juego. Menú: nueva partida o continuación. F11: pantalla completa.
- Hay sonido, tres ritmos de partida, registro de jugadas, reparto automático, estadísticas locales (partidas/victorias) y un guardado en turnos humanos estables. Si se interrumpe una animación, se conserva el último turno estable.

## Reglas y decisiones
Tres perfiles configurados:
- Academia: ronda 2, caída 2, limpia 2, combinación 4. Desde 30, no ronda. A 38, solo caída. Cartón disponible antes de 38.
- Clásico (adaptación de Pagat): ronda 4, combinación 4, caída en ronda +10 al terminar el reparto (automática), cartón permitido desde 38.
- Familiar: ronda 2 y combinación de caída/limpia de 2 puntos. A 38, solo caída.

Todos: 40 naipes, cinco por tanda, captura por igualdad o suma, extensión ascendente A–7–J–Q–K, caída solo por igualdad inmediata dentro de la misma tanda, limpia, doble ronda (victoria inmediata), cartón 20=6 más extras redondeados, mayoría inferior a 20=2, empate a favor del equipo no repartidor. Cartas de mesa sobrantes no cuentan. Se rota el repartidor al agotar la baraja. No se penaliza no tomar una captura base; la secuencia se completa automáticamente. La IA usa cartas públicas y su propia mano, no ve la mano oculta del adversario para decidir. El nivel Maestro es una heurística de riesgo, no búsqueda exhaustiva.

En parejas se juega con tres bots; aún no hay multijugador humano en red ni local por turnos. La ronda y sus bonificaciones se detectan automáticamente: no se han implementado sanciones arbitrales, anuncios manuales ni campeonatos. No pretende representar todas las variantes ecuatorianas. La puntuación se limita a 40; se gana inmediatamente. Fuentes de reglas: https://www.pagat.com/fishing/cuarenta.html y https://play40.app/rules (separar variantes, no son idénticas). La modalidad Academia sigue la partida de aprendizaje del usuario.

## Recursos y rendimiento
Mesa cenital 2D, texturas PNG de 640 × 896, figuras de grabado ilustradas por IA con composición reversible, índices y palos dibujados independientemente, fondo de mesa de 2400 × 1350, sombras y animaciones. Siete efectos originales sintetizados en estéreo PCM 48 kHz/16 bits: reparto, lanzamiento, captura, caída, limpia, combinación y victoria. No son grabaciones profesionales de casino. Renderer Compatibility. Objetivo 60 FPS, sin medición real. Motor de reglas e IA conservados.

Para reutilizar Godot de v0.1 o v0.2, copia la carpeta `.engine` de la versión anterior dentro de esta nueva carpeta antes de ejecutar `JUGAR.cmd`. No hace falta descargarlo otra vez. La versión anterior no se modifica.

## Pruebas y exportación
`PRUEBAS.cmd` ejecuta el conjunto de pruebas de reglas en Godot. También: `godot --headless --path . --script res://tests/test_rules.gd`. Las pruebas de reglas y explicaciones se incluyen pero **no pudieron ejecutarse en el entorno de creación** porque no tenía Godot disponible. Se revisaron estáticamente recursos, rutas y cambios. Los registros de importación y ejecución quedan como `godot-import.log` y `godot-game.log`.

Para generar un EXE autónomo: en Godot, Editor > Manage Export Templates > instalar las plantillas de tu versión. Project > Export > Windows Desktop > Export Project. El preset incluido crea `build/Cuarenta_Royal_Edition.exe` con PCK integrado. Es necesario comprobarlo en Windows. Ninguna copia de Godot ni de fuentes tipográficas se redistribuye en este ZIP.

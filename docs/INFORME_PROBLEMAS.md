# Informe de problemas, dificultades y soluciones

Fecha del informe: 8 de octubre de 2026
Rama actual: `refactor-vapor-vercel`

Este informe resume los problemas que tuvo el proyecto, cómo se resolvieron y qué sigue pendiente. Se basa en el historial de Git (de octubre de 2024 al 6 de octubre de 2026), en la documentación de `docs/` y en el estado actual del proyecto de Xcode.

## Resumen

| Etapa | Fecha | Problema principal | Resultado |
| --- | --- | --- | --- |
| Migración a iOS 18 y Swift 6 | Oct 2024 | La API de Google/Firebase fallaba y Swift 6 daba errores de concurrencia | Firebase se desacopla parcialmente y el proyecto sube a Swift 6 |
| Refactorización (PR #49) | 8 sep 2026 | Favoritos acoplados, errores sin gestionar y cierres por accesos forzados | Cliente de red con protocolos, errores tipados y análisis de imágenes seguro |
| Cambio de API (PR #50) | 19 sep 2026 | Los endpoints antiguos dejaron de responder | Migración a `dragonball-api.com` y filtros nuevos |
| Backend propio | 5–6 oct 2026 | Dependencia de Firebase, sin servidor propio ni modo online | Backend Vapor + PostgreSQL (Neon) preparado para Vercel y juego de cartas |

---

## 1. Inestabilidad de Google/Firebase y paso a Swift 6 (octubre 2024)

**Problemas**
- La API de Google/Firebase no funcionaba bien, y por eso se bloqueaba el acceso al resto de la app.
- Al subir a iOS 18 y Swift 6, la concurrencia estricta mostraba errores en los modelos y servicios.

**Soluciones**
- Se desacopló Firebase del arranque para que la wiki y los juegos se pudieran usar sin él (commit `464a85f`).
- `getCharacters` pasó a una extensión de protocolo (`Tools/Extension/ExtensionProtocol.swift`).
- Se actualizó el proyecto a iOS 18 y Swift 6 (`ae7952f`, `977d38b`).

---

## 2. Refactorización de red, favoritos e interfaz (8 de septiembre de 2026, PR #49)

**Problemas**
- La wiki y los favoritos tenían servicios distintos y estaban acoplados a `URLSession`.
- Los errores de red solo salían en la consola. El usuario no veía nada.
- El análisis de colores de las imágenes hacía accesos forzados (`!`) que podían cerrar la app.
- El procesamiento de píxeles se hacía en el hilo principal.
- La vista principal tenía un fondo duplicado y la pestaña «Opciones» tenía un texto incorrecto.

**Soluciones**
- Nuevo cliente de red reutilizable (`NetworkClient`, `NetworkClientProtocol`, `URLSessionProtocol`) con errores diferenciados: URL, conexión, HTTP y decodificación.
- `CharacterMapping.swift` convierte el modelo de la API al modelo que ya usaban las vistas, así que la interfaz no tuvo que cambiar.
- `FavoritesViewModel` recibe el servicio por inyección, lo que permite probarlo.
- El procesamiento de imagen se hace fuera del `MainActor` con datos `Sendable`, y los accesos forzados se sustituyeron por comprobaciones seguras.
- Se corrigieron el fondo duplicado y el texto de la pestaña.
- Resultado: la compilación del esquema `DragonBallSwift` terminó bien con Xcode 26.6 en el simulador iPhone 17 Pro Max.

---

## 3. Los endpoints antiguos dejaron de responder (19 de septiembre de 2026, PR #50)

**Problemas**
- `www.dragonballapi.com` y `apidragonball.vercel.app` dejaron de funcionar, y con ellos la wiki y los favoritos.
- La nueva API no tiene rutas por saga (DB, DBZ, GT…), así que las categorías antiguas ya no tenían datos.
- Cuando una búsqueda no encontraba nada, el buscador volvía a mostrar todos los personajes.
- Las imágenes de detalle salían estiradas o aplastadas.
- Google Sign-In daba errores con la concurrencia estricta de Swift 6.

**Soluciones**
- Migración a `https://dragonball-api.com/api/characters`.
- Las sagas se sustituyeron por filtros locales sobre `race` y `affiliation`: todos, Guerreros Z, villanos, Saiyans y androides.
- Una búsqueda sin coincidencias ahora muestra una lista vacía.
- Se añadieron estados de carga y de error con un botón para reintentar.
- `.scaledToFit()` mantiene la proporción de las imágenes.
- Google Sign-In se adaptó a Swift 6.

---

## 4. Sustituir Firebase por un backend propio con Vapor (5–6 de octubre de 2026)

### 4.1 Arquitectura y seguridad

**Problemas**
- Firebase Authentication y Firestore eran una dependencia externa inestable que no controlábamos.
- No había servidor propio para sesiones, favoritos ni partidas online.
- El requisito era no pagar: nada de planes de pago ni tarjeta.

**Soluciones**
- Nueva carpeta `Backend/` con Vapor, Fluent, PostgreSQL y JWTKit (Swift 6.2).
- Se quitaron `GoogleService-Info.plist`, `FirebaseAuthServices` y `FavoriteCharacterDataService`. Firebase ya no se enlaza.
- Login: la app obtiene el ID token de Google y lo envía a `POST /v1/auth/google`. El servidor comprueba la firma, el emisor, la audiencia y la caducidad, y luego emite una sesión aleatoria de 7 días. En la base solo se guarda su hash SHA-256.
- En la app, `BackendClient` guarda la sesión en Keychain e invalida **solo** la sesión que recibió el 401. Así, una respuesta antigua no puede cerrar una cuenta nueva.
- Antes de publicar respuestas, `FavoritesViewModel` comprueba la revisión de sesión y el usuario. Así se evita que los favoritos de una cuenta salgan en otra.
- Cada consulta saca el usuario de la sesión verificada, nunca de un ID que envíe el cliente.
- Hosting gratuito: Vercel Hobby con Container Images (`Dockerfile.vercel`) y PostgreSQL en Neon Free. Se descartó Render porque su base gratuita caduca a los 30 días.
- `AUTO_MIGRATE=false` en producción, para que varias instancias no ejecuten migraciones a la vez.
- `BackendBaseURL` usa un valor de ejemplo a propósito (`YOUR_PROJECT`). La app avisa de que falta configuración en lugar de enviar credenciales a un destino inventado. Además, solo acepta HTTPS.
- Plazo de petición de 90 segundos para aguantar el arranque en frío de Neon y Vercel, sin reintentos automáticos que dupliquen escrituras.

### 4.2 Juego de cartas y modo online

**Problemas**
- Había que mantener las reglas iguales en la app y en el servidor, sin duplicar código.
- En el modo online había que evitar trampas (ver manos ajenas o el orden del mazo) y conflictos entre varias instancias del servidor.
- El nombre, el logo y el diseño de UNO tienen protección de marca.

**Soluciones**
- Un único motor de reglas en `Backend/Sources/CardRules`. Xcode compila esos mismos archivos y Vapor los importa como módulo.
- El servidor manda en la partida: comprueba pertenencia, turno, versión, posesión y legalidad de cada carta. Cada jugador recibe solo su mano y el número de cartas de los demás.
- `SELECT FOR UPDATE` dentro de una transacción, más un número de versión, para evitar jugadas duplicadas o simultáneas.
- Consulta del estado cada 2 s mientras la pantalla está activa. No se usan WebSockets para simplificar el despliegue en Vercel.
- Las salas caducan a las 24 h, con un máximo de 5 salas activas por usuario.
- No se usan el nombre, el logo ni el diseño de UNO.

### 4.3 Otros arreglos de esta etapa

- **Memoria:** se bloquea la tercera carta mientras se resuelve una pareja, las tareas pendientes se cancelan al reiniciar y se añaden límites por dificultad.
- **Tetrix:** ya no se escriben índices negativos cuando una pieza se fija en el borde superior. Los controles respetan la pausa y el temporizador ya no retiene el modelo.
- **Reproductor:** una sola fuente de verdad, cancelación del progreso al pausar o cambiar de canción, y un MP3 ausente ya no cierra la app.
- **Wiki:** la carga empieza en `.task` y no en el constructor. La búsqueda funciona aunque se escriba antes de que termine la carga, y se eliminan los IDs repetidos entre páginas.

---

## 5. Dificultades del entorno durante la validación

| Dificultad | Cómo se resolvió |
| --- | --- |
| La compilación completa en Xcode se bloqueó por los permisos de la caché de Swift Package Manager | Se compilaron las 75 fuentes del target con un paquete temporal que usa las dependencias reales fijadas en `Package.resolved` |
| CoreSimulator no estaba disponible | No se pudo probar la interfaz. Queda como pendiente |
| Los metadatos de Finder impedían firmar el bundle de pruebas del backend | Se copió el bundle a una carpeta temporal, se firmó allí y se ejecutaron las pruebas XCTest |
| El entorno ya aislado no dejaba abrir un segundo sandbox para las macros | `scripts/test.sh` usa `-disable-sandbox` solo para el compilador. Esto no afecta a la app final |
| No había Docker | No se construyó la imagen de Vercel en local |
| No había PostgreSQL real | Las pruebas del backend usan SQLite en memoria, que no valida los bloqueos `FOR UPDATE` |

**Lo que sí se comprobó:**
- 23 comprobaciones de regresión de la app, que pasan con Swift 6.
- Las pruebas del backend: login y favoritos, expiración y aislamiento de salas, privacidad del estado, cartas especiales, jugadas rechazadas y 100 partidas completas sin perder ninguna de las 108 cartas.
- `/health` responde 200 en local.

---

## 6. Pendiente

1. Crear la base en Neon, ejecutar `swift run Run migrate --yes` y desplegar en Vercel.
2. Configurar un cliente OAuth de Google propio. Los IDs actuales vienen del proyecto original.
3. Sustituir `BackendBaseURL` por la URL HTTPS real.
4. Probar en un dispositivo real: login, cambio de cuenta, favoritos, Live Activity y el flujo online `join/start/actions` contra PostgreSQL.
5. Compilar el proyecto completo en Xcode. En el navegador del proyecto se ven referencias que conviene revisar:
   - archivos de `CardRules` referenciados como `ViewModel/GamesViews/../../../Backend/...`;
   - `FavoriteCharacterStore.swift` dentro de una ruta anidada `ViewModel/DragonBallSwift/...`;
   - grupos «Recovered References»;
   - `Products/DragonBallSwift.app` y `AudioPlayerDynamicIslandExtension.appex` dentro de grupos de código.
6. Los favoritos antiguos de Firestore no se han migrado. Para hacerlo hay que vincular las identidades de Google verificadas.
7. Falta un límite distribuido de peticiones, paginación de favoritos, accesibilidad (VoiceOver, Dynamic Type), soporte de iPad y revisar los derechos de las imágenes y la música antes de publicar.

# wsdash

Standalone TUI dashboard. Install: make install. Usage: wsdash --backend fake. Config at ~/.config/wsdash/config.toml. Roots ~/dev; projects prdash, gitdash, tsk, vroom, dbx, cdx.
## Layout de la pantalla

Cuatro cajas con borde redondeado: **Projects** (izquierda, ~30%), **Detail**
(derecha arriba, 6 líneas fijas), **Agents** (derecha abajo) y **Keybinds**
(abajo, ancho completo). Cada proyecto muestra su rama junto al nombre.

`tab`/`shift+tab` alternan la columna activa (Projects ↔ Agents); `h`/`l` y
`←`/`→` siguen funcionando como alias. `/` abre un buscador fuzzy sobre los
proyectos; `f` muestra u oculta los proyectos descubiertos por escaneo.
`j`/`k`/`g`/`G` mueven dentro de la columna. `enter`
sobre un proyecto lo arranca y cierra la TUI; `enter` sobre un agente salta a su
tab y también cierra. Ver `docs/FEATURES.md`.

Al salir, `wsdash` devuelve **código 10** cuando la TUI se cerró porque lanzó un
proyecto, y **0** en una salida normal (`q`/`ctrl+c`, o tras saltar a un agente).
Ese 10 es lo que usa el wrapper de fish para distinguir un lanzamiento de un
cierre normal; los errores siguen saliendo con 1.

## CI

Un solo workflow, `.github/workflows/ci.yml`, para cada commit: todo push a
cualquier rama y todo PR. Jobs `Lint` (fmt-check y luego golangci-lint), `Vuln`
(govulncheck, **no** es check requerido: necesita red), `Test` (gate de cobertura
del diff, sin suelo sobre el total) y `Mutation` (solo PR no draft). Ya no hay
`ci-fast.yml`: el workflow gemelo duplicaba la señal. Local: `make check` =
fmt-check + build + lint + vuln + test; `make coverage-check` = gate de cobertura;
`make mutate-all` = calibración de mutación (obligatoria antes de que el job
Mutation pueda pasar: el allowlist está vacío a propósito).

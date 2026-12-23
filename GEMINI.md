# 🏛️ Perdón por pasarme — Reglas Locales del Proyecto (`output/PerdonPorPasarme/`)

Este directorio contiene la aplicación Flutter **Perdón por pasarme**, construida bajo la **AMG Flutter Software Factory v2.4** y **Spec-Flow 2.0**.

## 1. Reglas y Gobernanza Obligatorias (SSoT en la raíz de la fábrica)
Antes de planificar, auditar o implementar cualquier cambio no trivial, es **OBLIGATORIO** consultar la Única Fuente de Verdad en `../../.agents/` (prohibido duplicar `.agents/` en este directorio):
1. **Reglas Globales de Ingeniería (AMG v2.4):** [`antigravity_global_rules.md`](../../.agents/rules/antigravity_global_rules.md)
2. **Estatuto de Gobernanza y 7 Super-Agentes:** [`gobernanza/SKILL.md`](../../.agents/skills/gobernanza/SKILL.md)
3. **Regla Visual del Proyecto (Liquid Glass Minimal):** [`perdon_por_pasarme_design_rules.md`](../../.agents/rules/projects/perdon_por_pasarme_design_rules.md)
4. **Vacunas Técnicas (Knowledge Base):** [`knowledge_base/README.md`](../../knowledge_base/README.md)

## 2. Estándares Innegociables en `output/PerdonPorPasarme/`
1. **Plataforma:** Android-only (`minSdk 26+`) con integración nativa Kotlin (`UsageStatsManager`, `AccessibilityService`, `SYSTEM_ALERT_WINDOW`).
2. **Clean Architecture:** Separación estricta en `lib/app/`, `lib/core/`, `lib/features/<feature>/{domain,data,presentation}/`.
3. **Zero-Hardcode + Anti-AI Design:** Todo texto via `AppLocalizations` (`lib/l10n/`), todo color/token desde `lib/core/design_system/` (*Porcelain Light* + *Obsidian Dark*, sincronizado por defecto con `ThemeMode.system` + mini selector discreto). Cero neones, cero emojis como iconos de UI.
4. **Pureza de BLoC y Slivers:** Handlers `on<Event>` y `UseCase.call()` `<= 10 líneas`; listas con `CustomScrollView` + `Slivers`.
5. **Comandos Exclusivos de Directorio:** Ejecutar siempre `flutter pub get`, `dart analyze` y `flutter test` dentro de `output/PerdonPorPasarme/`.
6. **Sincronización con Vibora Control:** Al cerrar hitos relevantes, ejecutar `npm run sync` en `C:\Users\javir\.gemini\antigravity\scratch\angular-factory`.

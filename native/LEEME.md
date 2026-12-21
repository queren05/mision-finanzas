# Caudal

App de gastos para iPhone (SwiftUI, iOS 17 o superior). Todo se guarda en el propio iPhone: no se conecta a ningún servidor ni manda datos a ningún sitio.

## Compilar

1. Instala XcodeGen: `brew install xcodegen`
2. En esta carpeta: `xcodegen generate`
3. Abre `Caudal.xcodeproj`, elige tu equipo en «Signing & Capabilities» y ejecútala.

## Qué lleva

- Gastos, ingresos y traspasos entre cuentas.
- Categorías con presupuesto al mes y análisis.
- Recurrentes (suscripciones, recibos).
- Gastos automáticos con Apple Pay mediante Atajos (`caudal://` y la acción «Apuntar gasto»).
- Copia de seguridad en un archivo (Más → Copia de seguridad).
- Face ID, ocultar importes y personalización.

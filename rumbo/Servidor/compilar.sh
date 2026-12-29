#!/bin/sh
# compila la lógica de Rumbo (la misma que la app) para que la use la versión web: compilar.sh <salida>
cd "$(dirname "$0")/.." || exit 1
T=$(mktemp -d)
sed 's/^import SwiftUI/import Foundation/' Rumbo/Model/Films.swift | sed '/^\/\/\/ buscador del catálogo/,$d' > "$T/Films.swift"
sed 's/^import SwiftUI/import Foundation/' Rumbo/Model/Ratings.swift | sed '/^enum Ratings/,$d' > "$T/Ratings.swift"
{ echo 'import Foundation'; sed -n '/^struct SmokeAttempt/,/^private let smokeGreen/p' Rumbo/Views/SmokeView.swift | sed '/^private let smokeGreen/d'; } > "$T/Smoke.swift"
mkdir "$T/m" && cp Servidor/main.swift "$T/m/main.swift"
swiftc -O -static-stdlib -swift-version 5 Rumbo/Support/Day.swift Rumbo/Model/Models.swift Rumbo/Model/Year.swift Rumbo/Model/Gym.swift Rumbo/Model/Ejercicios.swift Rumbo/Model/Perfil.swift Rumbo/Model/Food.swift Rumbo/Model/Deseo.swift Rumbo/Model/Diario.swift "$T"/*.swift "$T/m/main.swift" -o "$1"
R=$?; rm -rf "$T"; exit $R

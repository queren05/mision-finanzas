#!/bin/sh
# compila la lógica (sin pantallas) y la prueba
cd "$(dirname "$0")/.." || exit 1
T=$(mktemp -d)
swiftc -swift-version 5 Rumbo/Support/Day.swift Rumbo/Model/Year.swift Rumbo/Model/Gym.swift Rumbo/Model/Ejercicios.swift Rumbo/Model/Perfil.swift Rumbo/Model/Food.swift Rumbo/Model/Deseo.swift Rumbo/Model/Diario.swift Rumbo/Model/IA.swift Tests/main.swift -o "$T/t" && "$T/t"
R=$?; rm -rf "$T"; exit $R

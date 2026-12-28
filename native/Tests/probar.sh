#!/bin/sh
# compila la lógica (sin pantallas) y la prueba
cd "$(dirname "$0")/.." || exit 1
T=$(mktemp -d)
sed 's/^import SwiftUI/import Foundation/' Caudal/Model/Work.swift | sed '/^extension Store/,$d' > "$T/Work.swift"
sed '/^extension ServerCopy/,$d' Caudal/Model/Payslip.swift > "$T/Payslip.swift"
echo 'import Foundation
enum Money { static func num(_ v: Double) -> String { String(format: "%.2f", v) } }' > "$T/Money.swift"
echo 'struct WLook: Codable, Hashable { var fondo = "noche"; var color = ""; var hide = false }' > "$T/WLook.swift"
swiftc -swift-version 5 Caudal/Support/Day.swift Caudal/Model/Models.swift "$T/Payslip.swift" "$T/Work.swift" "$T/Money.swift" "$T/WLook.swift" Caudal/Model/Plan.swift Caudal/Model/Aviso.swift Tests/main.swift -o "$T/t" && "$T/t" "$@"
R=$?
rm -rf "$T"
exit $R

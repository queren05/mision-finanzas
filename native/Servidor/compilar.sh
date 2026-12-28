#!/bin/sh
# compila el lector de avisos para el servidor (un solo archivo, sin dependencias de Swift)
cd "$(dirname "$0")/.." || exit 1
T=$(mktemp -d)
sed 's/^import SwiftUI/import Foundation/' Caudal/Model/Work.swift | sed '/^extension Store/,$d' > "$T/Work.swift"
sed '/^extension ServerCopy/,$d' Caudal/Model/Payslip.swift > "$T/Payslip.swift"
echo 'import Foundation
enum Money { static func num(_ v: Double) -> String { String(format: "%.2f", v) } }' > "$T/Money.swift"
echo 'import Foundation
final class Store { var state: AppState; init(_ s: AppState) { state = s } }' > "$T/Store.swift"
(echo 'import Foundation'; sed -n '/^struct WLook/p; /^struct WidgetData/,/var debts: Double?/p' Shared/WidgetData.swift; echo '}') > "$T/WLook.swift"
swiftc -O -static-stdlib -swift-version 5 Caudal/Support/Day.swift Caudal/Model/Models.swift "$T"/*.swift Caudal/Model/Plan.swift Caudal/Model/Cuentas.swift Caudal/Model/Allowance.swift Caudal/Model/Aviso.swift Servidor/main.swift -o "$1"
R=$?; rm -rf "$T"; exit $R

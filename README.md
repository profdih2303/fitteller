# FitTeller

Kalorienzähler als Web-App (PWA): Tagebuch, Makros, Wasser, Gewicht – mit Schweizer Produktdatenbank (Migros, Coop, Lidl, Aldi, Denner …) und Barcode-Scanner über die Handykamera. Läuft komplett im Browser, Daten bleiben lokal auf dem Gerät.

## Benutzen
Seite auf dem Handy öffnen → im Browser-Menü „Zum Startbildschirm hinzufügen“. Danach funktioniert die App auch offline.

## Datenbank aktualisieren
1. Export herunterladen: https://static.openfoodfacts.org/data/en.openfoodfacts.org.products.csv.gz
2. `powershell -ExecutionPolicy Bypass -File tools/build-db.ps1 -In <pfad-zur-csv.gz> -Out data/products.js`

## Quellen & Lizenzen
- Produktdaten: [Open Food Facts](https://world.openfoodfacts.org), lizenziert unter der [Open Database License (ODbL)](https://opendatacommons.org/licenses/odbl/1-0/). Werte werden von der Community erfasst und können Fehler enthalten.
- Barcode-Erkennung: [ZXing (@zxing/library)](https://github.com/zxing-js/library), Apache-2.0.
- Nährwert- und Bedarfsangaben sind Richtwerte, keine medizinische Beratung.

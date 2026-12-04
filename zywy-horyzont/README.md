# Żywy Horyzont 1.0.0

Osobna tarcza Connect IQ dla Garmin fēnix 7X Pro i wersji Solar bez Wi‑Fi.
Solar Rings nie jest zależnością. Bez IMGW, serwera, ciągłych animacji
i uruchamiania GPS przez tarczę.

## Układ

Data bezpośrednio pod dużą godziną. Niżej tętno, kroki, Body Battery,
temperatura oraz sąsiednia temperatura odczuwalna (`ODCZ.`).
Poziom baterii zegarka to całe procenty z ikoną. Dno tarczy pokazuje
czas do końca zmierzchu cywilnego (`ZMR.`) albo do świtu cywilnego.
Kreska oznacza brak danych, a szare serce oznacza ostatni dostępny
pomiar tętna sprzed maksymalnie 5 minut zamiast bieżącego odczytu.

## Jak działa scena

- **Auto:** Garmin Weather lub niedawny odczyt pozycji, który już istnieje
  (np. po aktywności). Polskę rozpoznajemy z wbudowanych, przybliżonych
  stref, nie z granic miejscowości. Brak danych nie zmienia ostatniej sceny.
  Bez danych lokalizacji tarcza nie zgaduje godzin świtu czy zmierzchu.
- **Ręcznie:** w ustawieniach Connect IQ dostępne są miasto, górskie
  miasteczko, góry/las, wybrzeże i pola. Wieże krakowskie są lokalnym
  akcentem, nie domyślną panoramą każdego miasta.
- **Pogoda:** warstwy oparte na ostatniej obserwacji Garmin Weather,
  nie na ostrzeżeniach. Dane starsze niż 3 godziny znikają. Wiatr od
  8 m/s (około 29 km/h) pochyla drzewa i trawy, dodaje grzywy fal,
  przechyla opad lub rozwija flagę. Efekt nie jest wskaźnikiem porywów.
- **Niebo:** lokalne czasy wschodu i zachodu oraz civil twilight (−6°)
  liczone na zegarku. Łuk słońca jest ilustracyjny; położenie Księżyca
  to przybliżenie astronomiczne obserwowane z lokalnej pozycji, a wygląd
  to osiem etapów fazy. Oba ukrywane pod ciężkimi chmurami i mgłą.
  Można wyłączyć rysowanie ciał niebieskich w ustawieniach.
- **MIP:** uproszczona grafika o palecie 64 kolorów, bez odświeżania
  na sekundę. Scena i metryki mogą zmienić się przy odświeżeniu minutowym;
  odczyt pogody jest buforowany przez 5 minut.

## Sprawdzenie i budowa

W Connect IQ SDK 9.3:
```sh
monkeyc -d fenix7xpro -f monkey.jungle -y /path/to/developer_key.der -o ZywyHoryzont.prg
monkeyc -e -f monkey.jungle -y /path/to/developer_key.der -o ZywyHoryzont.iq
```

Powtórne testy geometrii (Node) i podglądy hostowe z tych samych metod
rysowania (Node + Python + Pillow):
```sh
node tests/render_trace.cjs
python tests/render_preview.py /tmp/horyzont-preview
```
Podglądy są renderami ze scen i układu źródłowego dla przykładowych
wejść, nie zdjęciami, ani zrzutami z urządzenia/symulatora. Ostateczna
czytelność na słońcu i wydajność baterii wymagają próby na zegarku.
Bitmapy czcionek są oparte na DejaVu, zob. notice w resources/fonts.

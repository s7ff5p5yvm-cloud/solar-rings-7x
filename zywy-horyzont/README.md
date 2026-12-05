# Żywy Horyzont 1.3.2

Wersja 1.3.2 usuwa wywołanie nieobsługiwane przez część oprogramowania Fenix 7X Pro przy porównywaniu lokalizacji. Krajobrazy i ustawienia pozostają bez zmian.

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

- **Auto:** pozycja obserwacji Garmin Weather lub niedawny odczyt pozycji,
  który już istnieje (np. po aktywności). Jeśli Garmin poda nazwę
  miejscowości i pozycja ją potwierdza, uwzględniamy nazwę. W przeciwnym
  razie decydują wbudowane, przybliżone strefy, nie granice działek,
  stan GPS na żywo ani odległość od brzegu. Nazwa ze starej stacji nie
  może przeważyć nad pozycją w innym regionie. Brak pozycji nie zmienia
  ostatniej sceny i nie powoduje zgadywania godzin świtu czy zmierzchu.
- **Ręcznie:** Connect IQ daje 9 opcji: duże miasto, górskie miasteczko,
  Beskidy i Gorce, wybrzeże, pola/niziny, jedno wspólne jezioro,
  Tatry i las nizinny. Układ wartości oraz zapisane wybory z 1.0 i 1.1
  pozostają zgodne. Wieże krakowskie są lokalnym akcentem, nie domyślną
  panoramą każdego miasta.
- **Przykłady:** Mikołajki, Giżycko, Czorsztyn, Niedzica, Solina,
  Polańczyk, Bartkowa-Posadowa i Mucharz wybierają wspólne jezioro;
  Zakopane wybiera Tatry, a Rabka górskie
  miasteczko; Koninki Beskidy i Gorce; Władysławowo morze; śródmieście
  Gdańska i Olsztyn miasto; Białowieża las; Łuczyce pola.
  To dobór reprezentatywnego krajobrazu, nie odwzorowanie widoku z GPS.
  Dawne ustawienie jeziora górskiego nadal działa i otwiera widok Jezioro.
- **Pogoda:** wspólne warstwy na wszystkich typach krajobrazu, w tym nad
  jeziorami i w Tatrach. Deszcz, śnieg, deszcz ze śniegiem, mgła, burza,
  grad, granulki lodu, sam lód oraz marznący deszcz mają odrębne efekty.
  Burza ma odrębną ciemniejszą kompozycję chmur i stałe, rozgałęzione
  wyładowanie dopasowane do każdego kadru. To bieżąca obserwacja, a nie
  symbol trafienia pioruna ani ostrzeżenie o burzy prognozowanej.
  Grad to większe jasne kulki, lód to błyski na pierwszym planie, a
  marznący deszcz dodaje do nich ukośne, lodowoniebieskie smugi.
  Wiatr pojawia się od 8 m/s (ok. 29 km/h) lub po bieżącym statusie
  wiatru w Garmin Weather. Wiatr jest wyraźnie widoczny jako jasne
  grzywy na wodzie i pochylone trawy albo flaga na lądzie. Na każdym
  krajobrazie, także podczas opadu, widać mały znak wiatru na niebie. Kierunek
  efektu odbija się w lewo/prawo. Efekty pozostają widoczne w opadach,
  których smugi też reagują na wiatr. Nie ma pracy w tle ani animacji
  co sekundę.
  Dane obserwacji starsze niż trzy godziny znikają; szansa opadu lub
  burzy nie oznacza zjawiska już trwającego. To ilustracja bieżącego
  raportu Garmin, nie ostrzeżenie IMGW ani potwierdzenie śliskości.
- **Niebo:** lokalne czasy wschodu i zachodu oraz civil twilight (−6°)
  liczone na zegarku. Łuk słońca jest ilustracyjny; położenie Księżyca
  to przybliżenie astronomiczne obserwowane z lokalnej pozycji, a wygląd
  to osiem etapów fazy. Oba ukrywane pod ciężkimi chmurami i mgłą.
  Można wyłączyć rysowanie ciał niebieskich w ustawieniach.
- **MIP:** ilustracje 280×118 są przygotowane w palecie 64 kolorów.
  Dziewięć typów to osobne ilustracje; krakowskie wieże, mglista Rabka
  i mgliste Mazury mają własne kadry zamiast nakładki na wszystkie widoki.
  Warianty sezonu, światła i pogody przygotowujemy podczas budowy, a tarcza
  odwołuje się tylko do jednej bitmapy naraz. Mgła i chmury są częścią
  kolorystyki, opady nakładają się na ilustrację. Zaznaczone na mapie
  kadru sylwetki drzew i zabudowy zasłaniają tarcze Słońca i Księżyca.
  Bez odświeżania na sekundę. Scenę oceniamy ponownie po zmianie nazwy
  miejsca lub wyraźnej zmianie pozycji, bez zapisu, gdy widok się nie zmienił.
  Pogodę, baterię i Body Battery odczytujemy co ok. 5 minut. Obliczenie
  Księżyca w sprzyjającym niebie jest buforowane do 8 minut; przy mgle,
  pełnym zachmurzeniu i wyłączonej opcji nie jest wykonywane. Brak
  osobnej pracy w tle. Rzeczywiste zużycie baterii nie jest zmierzone.

## Sprawdzenie i budowa

Wygeneruj zasoby z 12 oryginalnych ilustracji w `resources/landscapes`
(ok. 1–2 minut, Python 3.9+ i Pillow) i użyj Connect IQ SDK 9.3:
```sh
python3 -m pip install Pillow
python3 scripts/make_landscapes.py
monkeyc -d fenix7xpro -f monkey.jungle -y /path/to/developer_key.der -o ZywyHoryzont.prg
monkeyc -e -f monkey.jungle -y /path/to/developer_key.der -o ZywyHoryzont.iq
```

Powtórne testy geometrii (Node) i podglądy hostowe z tych samych metod
rysowania (Node + Python + Pillow; najpierw wygeneruj zasoby jak wyżej):
```sh
node tests/render_trace.cjs
python tests/render_preview.py /tmp/horyzont-preview
```
Podglądy są renderami ze scen i układu źródłowego dla przykładowych
wejść, nie zdjęciami, ani zrzutami z urządzenia/symulatora. Ostateczna
czytelność na słońcu i wydajność baterii wymagają próby na zegarku.
Bitmapy czcionek są oparte na DejaVu, zob. notice w resources/fonts.

# SF Kierowca – aplikacja kierowcy do Spedycji Flota

Aplikacja na Androida dla kierowców: statusy pracy (jazda, pauza, załadunek, rozładunek), czat ze spedycją, zdjęcia CMR i szkód, aktualna pozycja GPS i zapis trasy. Działa na bazie Supabase.

## Pobierz aplikację

👉 **[Pobierz aplikację SF Kierowca (APK)](https://github.com/konradsensor2-afk/kierowca-FLOTAz/raw/main/pobierz/SF_Kierowca.apk)**

Wersja 1.1 · Android 7 lub nowszy · każda firma ma własnych kierowców (kod firmy z programu Spedycja Flota 2.2)

1. Otwórz link w telefonie – plik pobierze się sam.
2. Zezwól na instalację z nieznanych źródeł.
3. Uruchom aplikację, wklej kod firmy (`SFK2-…`) od spedytora i kliknij „Utwórz konto”.
4. Poczekaj, aż spedytor przyjmie konto w programie Spedycja Flota.

## Co jest w repozytorium

| Folder | Zawartość |
| --- | --- |
| `aplikacja/www` | kod aplikacji kierowcy (HTML) – to, co jest w środku APK |
| `aplikacja/capacitor.config.json` | ustawienia pakietu Android (Capacitor) |
| `panel` | panel spedytora jako osobna strona |
| `supabase` | skrypt bazy – uruchom raz w Supabase → SQL Editor |
| `pobierz` | plik instalacyjny aplikacji (APK) |

## Dla właściciela

- Nowa wersja aplikacji = podmiana pliku `pobierz/SF_Kierowca.apk` – link dla kierowców się nie zmienia.
- Klucz do podpisywania (`.p12`) **nigdy** nie trafia na GitHub – jest zablokowany w `.gitignore`.

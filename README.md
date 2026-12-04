# SF Kierowca – aplikacja kierowcy do Spedycji Flota

Aplikacja na Androida dla kierowców: statusy pracy (jazda, pauza, załadunek, rozładunek), czat ze spedycją, zdjęcia CMR i szkód, aktualna pozycja GPS i zapis trasy. Działa na bazie Supabase.

## Pobierz aplikację

👉 **[Pobierz najnowszą wersję (APK)](../../releases/latest)**

1. Otwórz link w telefonie i kliknij plik `SF_Kierowca_….apk`.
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

## Dla właściciela

- Plik APK wystawiasz w **Releases**, nie w kodzie repozytorium.
- Klucz do podpisywania (`.p12`) **nigdy** nie trafia na GitHub – jest zablokowany w `.gitignore`.
- Nowa wersja = nowy release (`v2.1`, `v2.2`…). Link `releases/latest` zawsze prowadzi do najnowszej.

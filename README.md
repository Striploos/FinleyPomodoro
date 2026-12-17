<p align="center">
  <img src="assets/icon.png" alt="Finley Pomodoro" width="112" />
</p>

<h1 align="center">Finley Pomodoro</h1>

<p align="center">
  Pomodoro Aquarium avec mascotte requin façon Duolingo, pleine conscience (Apple Santé iOS &amp; Google Health Connect Android), calendriers Google &amp; Apple, widgets et conformité RGPD.
  Disponible sur Web/PWA, iOS, iPadOS, Android, Linux, macOS et Windows.
</p>

<p align="center">
  <a href="https://striploos.github.io/FinleyPomodoro/">Ouvrir l'application Web</a> ·
  <a href="https://github.com/Striploos/FinleyPomodoro/releases/latest">Dernière Release</a> ·
  <a href="privacy.html">Confidentialité &amp; RGPD</a>
</p>

---

## Téléchargements

Les dernières versions compilées sont publiées automatiquement dans la section [GitHub Releases](https://github.com/Striploos/FinleyPomodoro/releases/latest).

| Plateforme | Format | Téléchargement direct | Emplacement |
| --- | --- | --- | --- |
| **Web / PWA** | Navigateur | [striploos.github.io/FinleyPomodoro](https://striploos.github.io/FinleyPomodoro/) | GitHub Pages |
| **iPhone & iPad** | `.ipa` (HealthKit + WidgetKit) | [FinleyPomodoro.ipa](https://github.com/Striploos/FinleyPomodoro/releases/latest/download/FinleyPomodoro.ipa) | Dernière Release |
| **Android** | `.apk` (Health Connect + AppWidget) | [FinleyPomodoro.apk](https://github.com/Striploos/FinleyPomodoro/releases/latest/download/FinleyPomodoro.apk) | Dernière Release |
| **Linux** | `.AppImage` | [FinleyPomodoro-Linux-x86_64.AppImage](https://github.com/Striploos/FinleyPomodoro/releases/latest/download/FinleyPomodoro-Linux-x86_64.AppImage) | Dernière Release |
| **Linux (Arch / Manjaro)** | `.pacman` | [FinleyPomodoro-Linux-x64.pacman](https://github.com/Striploos/FinleyPomodoro/releases/latest/download/FinleyPomodoro-Linux-x64.pacman) | Dernière Release |
| **Linux (Debian / Ubuntu)** | `.deb` | [FinleyPomodoro-Linux-amd64.deb](https://github.com/Striploos/FinleyPomodoro/releases/latest/download/FinleyPomodoro-Linux-amd64.deb) | Dernière Release |
| **macOS** | `.dmg` (Apple Silicon & Intel) | [FinleyPomodoro-macOS-universal.dmg](https://github.com/Striploos/FinleyPomodoro/releases/latest/download/FinleyPomodoro-macOS-universal.dmg) | Dernière Release |
| **Windows** | `.exe` (Installeur x64) | [FinleyPomodoro-Windows-x64.exe](https://github.com/Striploos/FinleyPomodoro/releases/latest/download/FinleyPomodoro-Windows-x64.exe) | Dernière Release |

---

## Fonctionnalités principales

- **Aquarium évolutif** : chaque Pomodoro réussi fait apparaître un poisson aléatoire (`common`, `rare`, `epic`, `legendary`, `mythic`) dont la taille et la rareté augmentent avec la série. Tout abandon laisse un poisson mort.
- **Mascotte Requin (Finley) façon Duolingo** : humeurs dynamiques, compteur de série (*streak*) et gels de série.
- **Durée 100 % libre** : cliquez directement sur le minuteur circulaire pour régler de 1 à 180 min (*Focus*, *Pause*, *Pleine conscience*).
- **Authentification & Firebase dédié (`flowpomodoro-2026`)** : Google Sign-In ou e-mail/mot de passe, mode hors-ligne immédiat et synchronisation Cloud Firestore protégée par [firestore.rules](firestore.rules) et [storage.rules](storage.rules).
- **Santé & Calendriers** : Apple Santé (HealthKit iOS) & Google Health Connect (Android), Google Calendar & Apple Calendar (`.ics` / EventKit).
- **Wrapped de fin d'année & Notifications** : bilan annuel complet + notifications de cumul hebdomadaire et mensuel.
- **RGPD** : export JSON, effacement réel des sous-collections Firestore et politique détaillée dans [privacy.html](privacy.html).

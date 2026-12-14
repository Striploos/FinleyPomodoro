<p align="center">
  <img src="assets/icon.png" alt="FlowPomodoro" width="112" />
</p>

<h1 align="center">FlowPomodoro</h1>

<p align="center">
  Pomodoro Aquarium avec mascotte requin façon Duolingo, pleine conscience (Apple Santé iOS), calendriers Google &amp; Apple, widgets et conformité RGPD.
  Disponible sur Web/PWA, iOS, iPadOS, Android, Linux, macOS et Windows.
</p>

<p align="center">
  <a href="https://striploos.github.io/FlowPomodoro/">Ouvrir l'application Web</a> ·
  <a href="https://github.com/Striploos/FlowPomodoro/releases/latest">Dernière Release</a> ·
  <a href="privacy.html">Confidentialité &amp; RGPD</a>
</p>

---

## Fonctionnalités principales

- **Aquarium évolutif** : chaque Pomodoro réussi fait apparaître un poisson aléatoire (`common`, `rare`, `epic`, `legendary`). Tout abandon laisse un poisson mort dans l'aquarium.
- **Mascotte Requin (Finley) façon Duolingo** : humeurs dynamiques, rappels motivants, compteur de série (*streak*) et **gels de série** (*streak freeze*).
- **Durée 100 % libre** : minuteur personnalisable de 1 à 180 min + préréglages rapides + modes *Focus*, *Pause* et *Pleine conscience*.
- **Authentification & Firebase dédié** : connexion Google Sign-In ou e-mail/mot de passe, mode hors-ligne immédiat et synchronisation Cloud Firestore protégée par [firestore.rules](firestore.rules) et [storage.rules](storage.rules).
- **Calendriers Google & Apple** : ajout direct sur Google Calendar et export `.ics` / pont natif iOS EventKit pour Apple Calendrier.
- **Santé & Pleine conscience** : respiration guidée + enregistrement des minutes de pleine conscience dans **Apple Santé (HealthKit)** sur iOS.
- **Statistiques & Notifications** : suivi quotidien, graphique 7 jours, historique des sessions et notifications locales/Web.
- **Sound Design** : ambiance sonore procédurale (Océan, Bulles, Pluie, Abysses) + effets sonores WAV respectant le mode silencieux.
- **Widgets & Multi-plateforme** : WidgetKit (iOS/iPadOS), AppWidget (Android), mini-widget flottant (Web/Desktop Electron).
- **RGPD** : bannière de consentement, export JSON complet et suppression définitive du compte et des données.

---

## Architecture du dépôt

```text
.
├── index.html                  # Application principale (SPA / PWA)
├── i18n.js                     # Traductions (FR / EN)
├── privacy.html                # Politique de confidentialité & RGPD
├── sfx/                        # Effets sonores WAV
├── assets/ & icons/            # Icônes & manifest PWA
├── desktop/                    # Wrapper Electron (Linux, macOS, Windows)
├── native/
│   ├── ios/                    # Ponts HealthKit, EventKit, WidgetKit
│   └── android/                # AppWidgetProvider Android
├── scripts/
│   ├── sync-web.mjs            # Synchronisation vers www/ et desktop/
│   └── MainActivity.java       # Bridge Android Widget
├── firestore.rules             # Règles de sécurité Firestore
├── storage.rules               # Règles de sécurité Storage
└── .github/workflows/          # Pipelines CI/CD & CodeQL
```

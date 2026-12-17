# Notes d'erreurs & Suivi d'audit — FlowPomodoro

## 2026-12-15 — Audit Sécurité, UI/UX, Ergonomie & RGPD
- **GitHub Actions (`pages.yml`, `desktop-release.yml`, `android-apk.yml`)** :
  - `actions/upload-pages-artifact@v3` incompatible avec `deploy-pages@v4` -> passé à `@v4` et Pages activé en mode `workflow`.
  - `pacman` Electron sur Linux nécessitait `libarchive-tools` (`bsdtar`) -> ajouté dans `desktop-release.yml`.
  - `.gitignore` ignorait `native/android/` via `android/` -> corrigé en `/android/` et `/ios/`.
  - `Metadata.manualEntry()` et `client.metadata` dans `MainActivity.java` -> corrigé en `records.metadata.Metadata` + `new Metadata()`.
- **Firebase Auth (`striploos.github.io`)** :
  - Domaine `striploos.github.io` ajouté aux Domaines autorisés + fallback `signInWithRedirect` ajouté si popup bloquée.
- **Audit Phase 2–4** :
  - Effacement RGPD : suppression complète des sous-collections Firestore (`profile`, `aquarium`, `sessions`) avant `deleteUser`.
  - Sécurité : ajout `Content-Security-Policy`, `escapeHtml()` sur `innerHTML`, et garde `WWW_DIR + path.sep` dans `desktop/main.js`.
  - SEO / UX / RGPD : ajout `<h1>`, `canonical`, *Skip to content*, toggle mot de passe, bouton *Remonter en haut*, `@media print`, conservation UTM, FAQ accordéon, et liste exhaustive des sous-traitants dans `privacy.html`.

## 2026-12-17 — Audit fonctionnel (tests navigateur web, mobile, serveur Electron)
- Minutes du jour jamais remises à zéro et série affichée alors qu'un jour a été manqué -> `rollDay()` (minutes tirées de `dailyLog`).
- « Terminer » après 1 s donnait 1 min, un poisson et la série -> 1 minute minimum.
- Minuteur en `setInterval` décrémental, faux en arrière-plan -> calcul sur l'heure de fin.
- Texte « Pause... » pendant une session Study/Read/Fitness -> nom de la catégorie.
- Poisson mythique jusqu'à ~640 cm, refusé par `firestore.rules` (max 500) -> plafonné à 500.
- Suppression de compte : échec `deleteUser` masqué alors que le toast annonçait la suppression -> message d'erreur.
- Échap ferme maintenant les fenêtres.
- Widget minuteur Android : catégorie, durée et état jamais écrits -> ajoutés dans `MainActivity.java` (non compilé).

## 2026-12-17 — Pause auto, agenda, widgets iOS, design
- Fin de Pomodoro : le minuteur se charge d'une pause de 5 min (« Lancer la pause » / « Passer la pause »), sans poisson ni stats ; la ligne d'eau descend pendant la pause.
- Agenda : Google Calendar API (scope `calendar.events`, jeton 1 h en sessionStorage) sur web, PC et Android ; EventKit (accès complet) sur iOS ; .ics sinon. À faire côté Google Cloud : activer « Google Calendar API » et déclarer le scope dans l'écran de consentement OAuth.
- Widgets iOS : `scripts/add-ios-widget.rb` ajoute enfin la cible WidgetKit au projet Xcode (avant, le widget n'était jamais compilé). Minuteur interactif (`ToggleTimerIntent`, iOS 17) ; l'état est partagé par l'App Group, la clé `fp_timerChangedAtMs` décide qui est le plus récent entre l'app et le widget.
- Fenêtres en `<dialog>` natif, toast en popover (visible au-dessus des fenêtres), Échap / clic extérieur, contraste du thème clair.
- Formulaire agenda : la durée par défaut (celle du minuteur, parfois 1 min) était sous le `min="5"` du champ et bloquait l'envoi en silence -> `min="1"`.

## 2026-12-17 : piste D appliquée (aquarium en fond, Finley mascotte)
- Écran minuteur : anneau supprimé, gros chiffres arrondis, l'eau occupe tout l'écran (la surface ne réapparaît que pendant la pause).
- Poissons et Finley : déplacement par cibles aléatoires (`wander`), pauses au hasard, demi-tour progressif, queue qui bat. Tout s'arrête avec « réduire les animations ».
- Finley réagit : saut au succès, coule à l'abandon, se tortille pour rappeler qu'aucun Pomodoro n'est fait aujourd'hui (une fois par heure au plus), petit élan au départ.
- Piège de test : le panneau navigateur répond « Annuler » à `confirm()`, donc « Abandonner » ne fait rien sans surcharger `window.confirm`.

## 2026-12-17 : Finley v2 (de face, 8 poses) appliqué
- Les poses sont générées (script hors dépôt) dans `FIN_POSES` ; les couleurs passent par `--f-main/--f-light/--f-dark/--f-feet` et `[data-finley]`, donc un seul SVG par pose pour les trois espèces.
- Piège : la pose de pause (« danse ») dépend de `timer.running`, que `renderAll` n'appelle pas au démarrage ; `toggleStartPause` rappelle `setFinleyMood`.
- Widgets iOS : `FinleyMini` (SwiftUI) est une version simplifiée, non compilée sous Linux : à vérifier dans Xcode / la CI.

## 2026-12-17 : planche « refonte style D » reproduite dans l'app
- Accueil : barre du haut (objectif, série, menu « … »), grille des catégories plein écran, bulle de Finley ; Statistiques et Agenda sont des feuilles (`<dialog>`) ouvertes par `[data-sheet]`.
- Piège : dans `.fp-panel` (flex en colonne avec `overflow-y: auto`), un enfant en `overflow: hidden` est écrasé à 0 px ; d'où `.fp-panel > * { flex-shrink: 0 }`.
- Piège : un `keydown` envoyé sur `document` a `e.target === document`, sans `closest` ; utiliser `e.target.closest?.()`.

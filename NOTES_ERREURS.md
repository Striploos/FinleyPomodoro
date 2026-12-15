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

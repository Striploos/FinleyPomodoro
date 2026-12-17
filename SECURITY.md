# Politique de sécurité — FlowPomodoro

## Versions prises en charge

Seule la dernière version publiée sur la branche `main` (Web, iOS, iPadOS, Android et Desktop) bénéficie de correctifs de sécurité.

| Version | Prise en charge |
| --- | --- |
| `1.0.x` (`main`) | Oui |

## Signaler une vulnérabilité

Si vous découvrez une faille de sécurité dans FlowPomodoro (application web, règles Firestore/Storage, application Electron ou extensions mobiles), **ne créez pas d'issue publique**.

Utilisez le signalement privé GitHub activé sur ce dépôt :

1. Rendez-vous dans l'onglet **Security → Advisories** du dépôt.
2. Cliquez sur **Report a vulnerability** : [Signaler une vulnérabilité en privé](https://github.com/Striploos/FinleyPomodoro/security/advisories/new).
3. Décrivez les étapes de reproduction, l'impact estimé et, si possible, une piste de correction.

## Architecture et garanties de sécurité

- **Clé Firebase Web (`firebaseConfig.apiKey`)** : identifiant public de projet destiné au client navigateur/mobile. La sécurité des données repose exclusivement sur l'authentification Firebase, les règles strictes [firestore.rules](firestore.rules) et [storage.rules](storage.rules), ainsi que les restrictions de référents/API côté Google Cloud.
- **Isolation par utilisateur** : chaque utilisateur authentifié n'accède qu'à ses propres documents (`artifacts/{appId}/users/{uid}/...`). Aucun document ou bucket public n'est exposé.
- **Application Desktop (Electron)** : `contextIsolation: true`, `nodeIntegration: false`, `sandbox: true`, serveur local limité à `127.0.0.1` avec prévention de traversée de répertoire, et blocage des navigations non autorisées (`will-navigate` / `setWindowOpenHandler`).
- **Analyse continue** : CodeQL (`javascript-typescript` et `actions`), Dependabot et pipeline CI Qualité & Sécurité.
- **RGPD & effacement** : voir [privacy.html](privacy.html).

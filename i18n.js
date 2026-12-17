(function () {
  const TRANSLATIONS = {
    fr: {
      appTitle: "Finley Pomodoro",
      subtitle: "Focus • Aquarium • Pleine conscience",
      tabFocus: "Focus",
      tabAquarium: "Aquarium",
      tabStats: "Statistiques",
      tabMindfulness: "Santé",
      tabProfile: "Profil",
      startFocus: "Lancer le focus",
      pauseFocus: "Pause",
      resumeFocus: "Reprendre",
      abandonFocus: "Abandonner",
      completeNow: "Terminer",
      modeFocus: "Focus",
      modeBreak: "Pause",
      modeMindfulness: "Pleine conscience",
      customDuration: "Durée personnalisée (min)",
      aquariumTitle: "Mon Aquarium",
      fishAlive: "Poissons vivants",
      fishDead: "Poissons perdus",
      sharkTitle: "Finley le Requin",
      streakLabel: "Série",
      freezesLabel: "Gels de série",
      mindfulLabel: "Pleine conscience",
      rgpdTitle: "Confidentialité & RGPD",
      exportData: "Exporter mes données (JSON)",
      deleteAccount: "Supprimer mon compte et mes données"
    },
    en: {
      appTitle: "Finley Pomodoro",
      subtitle: "Focus • Aquarium • Mindfulness",
      tabFocus: "Focus",
      tabAquarium: "Aquarium",
      tabStats: "Statistics",
      tabMindfulness: "Health",
      tabProfile: "Profile",
      startFocus: "Start Focus",
      pauseFocus: "Pause",
      resumeFocus: "Resume",
      abandonFocus: "Abandon",
      completeNow: "Complete",
      modeFocus: "Focus",
      modeBreak: "Break",
      modeMindfulness: "Mindfulness",
      customDuration: "Custom duration (min)",
      aquariumTitle: "My Aquarium",
      fishAlive: "Living fish",
      fishDead: "Lost fish",
      sharkTitle: "Finley the Shark",
      streakLabel: "Streak",
      freezesLabel: "Streak Freezes",
      mindfulLabel: "Mindfulness",
      rgpdTitle: "Privacy & GDPR",
      exportData: "Export my data (JSON)",
      deleteAccount: "Delete my account and data"
    }
  };

  const lang = (navigator.language || "fr").toLowerCase().startsWith("en") ? "en" : "fr";
  window.FP_I18N = {
    lang,
    t(key) {
      return (TRANSLATIONS[this.lang] && TRANSLATIONS[this.lang][key]) || TRANSLATIONS.fr[key] || key;
    },
    setLang(nextLang) {
      if (TRANSLATIONS[nextLang]) this.lang = nextLang;
    }
  };
})();

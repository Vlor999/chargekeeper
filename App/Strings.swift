import Foundation

let languageKey = "language"

enum AppLanguage: String {
    case system, en, fr

    init(stored: String?) { self = stored.flatMap(AppLanguage.init(rawValue:)) ?? .system }

    func resolved(preferred: String?) -> AppLanguage {
        guard self == .system else { return self }
        return preferred?.hasPrefix(AppLanguage.fr.rawValue) == true ? .fr : .en
    }
}

var appLanguage: AppLanguage {
    AppLanguage(stored: UserDefaults.standard.string(forKey: languageKey)).resolved(preferred: Locale.preferredLanguages.first)
}

func tr(_ en: String, _ args: CVarArg...) -> String { tr(en, args) }

func tr(_ en: String, _ args: [CVarArg]) -> String {
    let s = appLanguage == .fr ? (french[en] ?? en) : en
    return args.isEmpty ? s : String(format: s, arguments: args)
}

var appLocale: Locale { uiLocale(language: appLanguage, preferred: Locale.preferredLanguages.first) }

func uiLocale(language: AppLanguage, preferred: String?) -> Locale {
    let code = language.rawValue
    return Locale(identifier: preferred.map { $0.hasPrefix(code) ? $0 : code } ?? code)
}

func number(_ v: Double, decimals: Int = 0) -> String {
    v.formatted(.number.precision(.fractionLength(decimals)).grouping(.never).locale(appLocale))
}

func celsius(_ v: Double?) -> String { v.map { number($0, decimals: 1) + " °C" } ?? "--" }

func watts(_ v: Double) -> String { number(v, decimals: 1) + " W" }

func dateTime(_ d: Date) -> String { d.formatted(Date.FormatStyle(date: .abbreviated, time: .shortened).locale(appLocale)) }

func approxDuration(_ t: TimeInterval) -> String {
    let m = max(Int((t / 60).rounded()), 1)
    return m < 60 ? tr("~%@ min", number(Double(m))) : tr("~%@ h %@ min", number(Double(m / 60)), String(format: "%02d", m % 60))
}

func localizedHistory(_ e: HistoryEntry) -> String {
    keepingUnitsWithNumbers(historyText(e, { tr($0, $1) }, { number($0, decimals: $1) }))
}

private func keepingUnitsWithNumbers(_ s: String) -> String {
    s.replacingOccurrences(of: #" (%|mAh|°C)"#, with: "\u{00A0}$1", options: .regularExpression)
}

let french: [String: String] = [
    "Dashboard": "Tableau de bord",
    "Settings…": "Réglages…",
    "Check for Updates…": "Rechercher des mises à jour…",
    "ChargeKeeper %@ is ready": "ChargeKeeper %@ est prête",
    "Install and Restart": "Installer et redémarrer",
    "Quit ChargeKeeper": "Quitter ChargeKeeper",
    "Charging service is off": "Service de charge inactif",
    "Allow “ChargeKeeper” in System Settings > General > Login Items > Allow in the Background.":
        "Autorisez « ChargeKeeper » dans Réglages Système > Général > Ouverture > Autoriser en arrière-plan.",
    "Open System Settings": "Ouvrir Réglages Système",
    "Starting the service…": "Démarrage du service…",
    "ChargeKeeper needs a system service to control charging.": "ChargeKeeper a besoin d'un service système pour piloter la charge.",
    "Turn On Service": "Activer le service",
    "ChargeKeeper service not running: open ChargeKeeper and enable it in System Settings > Login Items":
        "Le service ChargeKeeper ne tourne pas : ouvrez ChargeKeeper et activez-le dans Réglages Système > Ouverture",
    "ChargeKeeper service did not answer this request: it may be older than the app. Install the latest update, then restart the Mac.":
        "Le service ChargeKeeper n'a pas répondu à cette demande : il est peut-être plus ancien que l'app. Installez la dernière mise à jour, puis redémarrez le Mac.",
    "Hardware %@ · %@": "Matériel %@ · %@",
    "Hardware %@ · %@ · Limit %d %%": "Matériel %@ · %@ · Limite %d %%",
    "Charge limit": "Limite de recharge",
    "Idle: %d–%d %%": "Repos : %d–%d %%",
    "Discharge": "Décharge",
    "Charge to 100%": "Charger à 100 %",
    "Start Calibration": "Démarrer la calibration",
    "Stop Calibration": "Arrêter la calibration",
    "Pause": "Suspendre",
    "Native limit unavailable: SMC control only": "Limite native indisponible : contrôle SMC uniquement",
    "Connecting…": "Connexion…",
    "Charging": "En charge",
    "Charging paused": "Charge suspendue",
    "Idle": "Au repos",
    "Discharging": "Décharge",
    "Heat protection": "Protection thermique",
    "Calibration": "Calibration",
    "Stopped": "Arrêté",
    "Paused": "En pause",
    "%@ %% reached": "%@ %% atteint",
    "%@ %% held until unplugged": "%@ %% maintenu jusqu'au débranchement",
    "Held above the %@ %% limit": "Maintenu au-dessus de la limite de %@ %%",
    "%@ to %@ %%": "%@ jusqu'à %@ %%",
    "Step %d/%d": "Étape %d/%d",
    "Charge to %@ %%": "Charge à %@ %%",
    "Discharge to %@ %%": "Décharge à %@ %%",
    "Recharge to %@ %%": "Recharge à %@ %%",
    "Rest 1 h at %@ %%": "Pause 1 h à %@ %%",
    "Back to %@ %%": "Retour à %@ %%",
    "%@ min left": "encore %@ min",
    "~%@ min": "~%@ min",
    "~%@ h %@ min": "~%@ h %@ min",
    "Before: %@": "Avant : %@",
    "Plug in the adapter to continue calibration": "Branchez l'adaptateur pour poursuivre la calibration",
    "Power flow": "Flux de puissance",
    "How to read the power flow": "Comment lire le flux de puissance",
    "Left: where the power comes from. The adapter (or a display that charges the Mac), and the battery when it helps.":
        "À gauche : d'où vient la puissance. L'adaptateur (ou un écran qui recharge le Mac), et la batterie quand elle complète.",
    "Right: where it goes. The MacBook itself, the battery when it charges, and devices charging from the Mac's USB-C ports.":
        "À droite : où elle va. Le MacBook lui-même, la batterie quand elle se recharge, et les appareils rechargés par les ports USB-C du Mac.",
    "Example: 78 W come in. 15 W run the Mac, 55 W charge the battery and 8 W charge an iPhone.":
        "Exemple : 78 W arrivent. 15 W font tourner le Mac, 55 W rechargent la batterie et 8 W rechargent un iPhone.",
    "Each band is a share of its side. Each side has its own sensor, so the totals can differ by a few watts.":
        "Chaque bande est une part de son côté. Chaque côté a son propre capteur : les totaux peuvent différer de quelques watts.",
    "13.3 / 15 W: what a device draws, out of the most its port can supply.":
        "13.3 / 15 W : ce que consomme un appareil, sur le maximum que son port peut fournir.",
    "Adapter": "Adaptateur",
    "Power by component": "Consommation par composant",
    "Neural Engine": "Neural Engine",
    "Time": "Heure",
    "Power": "Puissance",
    "Battery": "Batterie",
    "Adapter too weak: the battery supplies %@": "Adaptateur trop faible : la batterie complète %@",
    " (adapter %d W)": " (adaptateur %d W)",
    " · charging from the Mac: %@": " · rechargé par le Mac : %@",
    "Show in menu": "Afficher dans le menu",
    "Sleep": "Suspension",
    "Charge": "Charge",
    "MagSafe LED": "LED MagSafe",
    "Schedule": "Planification",
    "General": "Général",
    "Language": "Langue",
    "Updates": "Mises à jour",
    "Install updates automatically": "Installer les mises à jour automatiquement",
    "Version %@": "Version %@",
    "Last check: %@": "Dernière vérification : %@",
    "Never checked": "Jamais vérifié",
    "About": "À propos",
    "Support ChargeKeeper": "Soutenir ChargeKeeper",
    "Free and ad-free. A coffee helps keep it going.": "Gratuit et sans publicité. Un café aide à le faire vivre.",
    "Buy me a coffee": "Offrir un café",
    "Send feedback": "Envoyer un avis",
    "An idea, a question, a bug? Opens a prefilled GitHub discussion, to write and post in your browser.":
        "Une idée, une question, un bug ? Ouvre une discussion GitHub préremplie, à écrire et publier dans le navigateur.",
    "Give feedback": "Donner mon avis",
    "Links": "Liens",
    "Source code": "Code source",
    "Download page": "Page de téléchargement",
    "Report an issue": "Signaler un problème",
    "Privacy": "Confidentialité",
    "Third-party licenses": "Licences tierces",
    "Feedback on ChargeKeeper": "Avis sur ChargeKeeper",
    "<!-- Your idea, question or remark. The context below helps understand it. -->":
        "<!-- Votre idée, question ou remarque. Le contexte ci-dessous aide à la comprendre. -->",
    "Context": "Contexte",
    "Version: %@": "Version : %@",
    "System: %@": "Système : %@",
    "Provided as is, without warranty (MIT License). ChargeKeeper uses undocumented macOS interfaces that may change: use it at your own risk. Independent project, not affiliated with or endorsed by Apple.":
        "Fourni tel quel, sans garantie (licence MIT). ChargeKeeper utilise des interfaces de macOS non documentées, susceptibles de changer : utilisation à vos risques. Projet indépendant, ni affilié à Apple ni approuvé par Apple.",
    "System": "Système",
    "Automatic discharge": "Décharge automatique",
    "Above the limit, the battery drains down to the limit even when plugged in. Paused during calibration.":
        "Au-dessus de la limite, la batterie se décharge jusqu'à la limite même branchée. En pause pendant la calibration.",
    "Idle range": "Plage de repos",
    "Recharge only below the idle range": "Ne recharger que sous la plage de repos",
    "Range: %d %%": "Plage : %d %%",
    "Stop charging when the battery is too hot": "Arrêter la charge si la batterie est trop chaude",
    "Max temp: %.0f °C": "Temp. max : %.0f °C",
    "Open at login": "Ouvrir à la connexion",
    "Shutdown": "Arrêt",
    "Keep the limit when the service stops": "Garder la limite quand le service s'arrête",
    "The system service applies the limit for every user account. This keeps it active if the service stops.":
        "Le service système applique la limite pour tous les comptes. Cette option la garde active s'il s'arrête.",
    "Freeze the charge level during sleep": "Figer le niveau de charge pendant la veille",
    "Prevent sleep until the limit is reached": "Empêcher la veille tant que la limite n'est pas atteinte",
    "Keep awake": "Garder éveillé",
    "Sleep is disabled for no reason (another tool or left over from a stop)":
        "La veille est désactivée sans raison (autre outil ou reste d'un arrêt)",
    "Turn Sleep Back On": "Réactiver la veille",
    "Run in Terminal:": "À lancer dans le Terminal :",
    "Keep awake could not start: macOS refused to block sleep": "« Garder éveillé » n'a pas pu démarrer : macOS a refusé de bloquer la veille",
    "Keep awake ended: time up": "Fin de « Garder éveillé » : durée écoulée",
    "Keep awake turned off: battery at %@ %%": "« Garder éveillé » désactivé : batterie à %@ %%",
    "Until turned off": "Jusqu'à désactivation",
    "Awake until turned off": "Éveillé jusqu'à désactivation",
    "Awake until %@": "Éveillé jusqu'à %@",
    "Keep awake off: battery below %@ %%": "« Garder éveillé » désactivé : batterie sous %@ %%",
    "Even with the lid closed": "Même capot fermé",
    "Turn off on battery below": "Désactiver sur batterie sous",
    "Keep awake is turned on from the menu. It prevents idle sleep; the display can still turn off.":
        "« Garder éveillé » s'active depuis le menu. Il empêche la mise en veille ; l'écran peut quand même s'éteindre.",
    "Sleep is also prevented while discharging on the adapter (clamshell mode).":
        "La suspension est aussi désactivée pendant la décharge sur secteur (mode clamshell).",
    "macOS energy mode": "Mode d'énergie macOS",
    "Low Power Mode: on": "Économie d'énergie : activer",
    "Performance mode: on": "Mode Performance : activer",
    "off": "désactiver",
    "System control": "Contrôle système",
    "Color by charge state": "Couleur selon la charge",
    "Always off": "Toujours éteinte",
    "Blinking orange while discharging": "Orange clignotant pendant la décharge",
    "Green: limit reached · Orange: charging or discharging toward the limit.":
        "Vert : limite atteinte · Orange : charge ou décharge vers la limite.",
    "Diagnostic": "Diagnostic",
    "Sampling interval": "Intervalle de mesure",
    "Off": "Désactivé",
    "CPU, GPU and Neural Engine power, measured by the service with powermetrics even when no window is open. Shorter is finer but costs more: about 3 % CPU at 1 s, 0.7 % at 5 s. Off hides the graphs.":
        "Consommation du CPU, du GPU et du Neural Engine, mesurée par le service avec powermetrics même sans fenêtre ouverte. Plus court est plus fin mais coûte plus : environ 3 % de CPU à 1 s, 0,7 % à 5 s. Désactivé masque les graphiques.",
    "Keep a diagnostic log": "Tenir un journal de diagnostic",
    "Keep: %d days": "Conserver : %d jours",
    "Keep: 1 day": "Conserver : 1 jour",
    "Folder": "Dossier",
    "Retention": "Conservation",
    "Open Folder": "Ouvrir le dossier",
    "Log": "Journal",
    "Written by the ChargeKeeper service on this Mac only: service start and stop, charge decisions, errors. Nothing is sent. Whole days older than the retention are deleted.":
        "Écrit par le service ChargeKeeper sur ce Mac uniquement : démarrage et arrêt du service, décisions de charge, erreurs. Rien n'est envoyé. Les jours entiers plus anciens que la durée de conservation sont supprimés.",
    "Level": "Niveau",
    "Warnings": "Avertissements",
    "Errors": "Erreurs",
    "Reload": "Relire",
    "Copy": "Copier",
    "Log off: no new entry.": "Journal désactivé : aucune nouvelle entrée.",
    "Error: %@": "Erreur : %@",
    "No entry": "Aucune entrée",
    "Latest entries": "Dernières entrées",
    "The %d most recent, newest first.": "Les %d plus récentes, la plus récente en haut.",
    "Set charge limit": "Définir la limite de recharge",
    "Pause charging": "Suspendre la charge",
    "Discharge to": "Décharger jusqu'à",
    "Turn on Low Power Mode": "Activer l'Économie d'énergie",
    "Turn off Low Power Mode": "Désactiver l'Économie d'énergie",
    "Never": "Ne pas répéter",
    "Daily": "Quotidienne",
    "Weekdays": "En semaine",
    "Weekly": "Hebdomadaire",
    "Every 2 weeks": "Toutes les 2 semaines",
    "Monthly": "Mensuelle",
    "Yearly": "Annuelle",
    "+ Task": "+ Tâche",
    "Monthly calibration": "Calibration mensuelle",
    "Calibration every 2 weeks": "Calibration toutes les 2 semaines",
    "Run missed tasks on wake": "Exécuter au réveil les tâches manquées",
    "History": "Historique",
    "Battery health": "Santé de la batterie",
    "Battery data unavailable.": "Données de la batterie indisponibles.",
    "Waiting for the ChargeKeeper service…": "En attente du service ChargeKeeper…",
    "Health": "Santé",
    "Health (nominal)": "Santé (nominale)",
    "Full charge capacity": "Capacité de charge complète",
    "Nominal capacity": "Capacité nominale",
    "Design capacity": "Capacité d'origine",
    "Cycle count": "Nombre de cycles",
    "Last calibration": "Dernière calibration",
    "Health over time": "Évolution de la santé",
    "Period": "Période",
    "3 months": "3 mois",
    "1 year": "1 an",
    "All": "Tout",
    "Not enough data yet: one point is recorded per day.": "Pas encore assez de données : un point est enregistré chaque jour.",
    "%@ points in %@": "%@ pt en %@",
    "1 day": "1 jour",
    "%d days": "%d jours",
    "%d months": "%d mois",
    "%d years": "%d ans",
    "no new cycle": "aucun nouveau cycle",
    "Health history unavailable: the ChargeKeeper service did not answer (restart it after an update).":
        "Historique de santé indisponible : le service ChargeKeeper n'a pas répondu (redémarrez-le après une mise à jour).",
    "+1 cycle": "1 cycle de plus",
    "+%d cycles": "%d cycles de plus",
    "Date": "Date",
    "Duration": "Durée",
    "Capacity": "Capacité",
    "Temperature": "Température",
    "%d h %02d min": "%d h %02d min",
    "Calibration complete": "Calibration terminée",
    "Finished %@": "Terminée le %@",
    "Action": "Action",
    "Repeat": "Répétition",
    "Value: %d %%": "Valeur : %d %%",
    "Calibration started": "Calibration démarrée",
    "Calibration stopped": "Calibration arrêtée",
    "Calibration over: back at the limit": "Fin de la calibration : retour à la limite",
    "Calibration: charging to 100 %": "Calibration : charge jusqu'à 100 %",
    "Calibration: discharging to 10 %": "Calibration : décharge jusqu'à 10 %",
    "Calibration: recharging to 100 %": "Calibration : recharge jusqu'à 100 %",
    "Calibration: resting 1 h at 100 %": "Calibration : pause d'1 h à 100 %",
    "Calibration: discharging back to the limit": "Calibration : décharge jusqu'à la limite",
    "Calibration complete: %@": "Calibration terminée : %@",
    "%@ → %@": "%@ → %@",
    "%@ mAh": "%@ mAh",
    "health %@ %%": "santé %@ %%",
    "%@ cycles": "%@ cycles",
    "%@ (%@ %%)": "%@ (%@ %%)",
    "Scheduled task: %@": "Tâche planifiée : %@",
    "Missed task run on wake: %@": "Tâche manquée exécutée au réveil : %@",
    "Missed task skipped: %@": "Tâche manquée ignorée : %@",
    "Charge limit set to %@ %%": "Limite de recharge réglée à %@ %%",
    "Calibration: adapter unplugged, plug it in to continue": "Calibration : adaptateur débranché, rebranchez-le pour continuer",
    "Heat protection: charging paused": "Protection thermique : charge suspendue",
    "Heat protection: charging paused at %@ °C": "Protection thermique : charge suspendue à %@ °C",
    "macOS charged the battery above the limit": "macOS a chargé la batterie au-delà de la limite",
    "macOS charged the battery above %@ %%": "macOS a chargé la batterie au-delà de %@ %%",
    "Battery is above the limit while plugged in (macOS charged it). ChargeKeeper holds this level and does not discharge. Turn on Automatic discharge to return to the limit.":
        "La batterie dépasse la limite sur secteur (chargée par macOS). ChargeKeeper maintient ce niveau sans décharger. Activez la décharge automatique pour revenir à la limite.",
    "Battery is above the paused level while plugged in (macOS charged it). Automatic discharge does not apply during a pause, which ends when you unplug.":
        "La batterie dépasse le niveau mis en pause sur secteur (chargée par macOS). La décharge automatique ne s'applique pas pendant une pause, qui prend fin au débranchement.",
    "Battery is above the limit while plugged in (macOS charged it). ChargeKeeper discharges it back to the limit.":
        "La batterie dépasse la limite sur secteur (chargée par macOS). ChargeKeeper la décharge jusqu'à la limite.",
    "macOS battery settings": "Réglages de batterie de macOS",
    "Apple's Charge Limit is set to %@ %% in System Settings. Set it to 100 %% to let ChargeKeeper manage charging.":
        "La limite de recharge d'Apple est réglée à %@ %% dans Réglages Système. Réglez-la sur 100 %% pour laisser ChargeKeeper gérer la recharge.",
    "Turn off Optimized Battery Charging in System Settings > Battery: it can conflict with ChargeKeeper's limit.":
        "Désactivez « Recharge optimisée de la batterie » dans Réglages Système > Batterie : elle peut entrer en conflit avec la limite de ChargeKeeper.",
    "Open Battery Settings": "Ouvrir les réglages Batterie",
    "Notifications": "Notifications",
    "Heat protection paused charging": "Charge suspendue par la protection thermique",
    "Charge limit reached": "Limite de recharge atteinte",
    "Keep awake turned off": "« Garder éveillé » désactivé",
    "On battery at %@ %%, below %@ %%.": "Sur batterie à %@ %%, sous %@ %%.",
    "Keep awake turned off on low battery": "« Garder éveillé » désactivé (batterie faible)",
    "Calibration needs the adapter": "Calibration en attente de l'adaptateur",
    "Calibration paused": "Calibration en pause",
    "Plug in the adapter to continue calibration.": "Branchez l'adaptateur pour continuer la calibration.",
    "Shown only while ChargeKeeper is running. Allow ChargeKeeper in System Settings > Notifications.":
        "Affichées seulement quand ChargeKeeper est ouvert. Autorisez ChargeKeeper dans Réglages Système > Notifications.",
    "Charging paused: battery at %@ °C (max %@ °C).": "Charge suspendue : batterie à %@ °C (max %@ °C).",
    "Battery at %@ %%. Charging paused at the limit.": "Batterie à %@ %%. Charge suspendue à la limite.",
    "Capacity: %@ → %@ mAh": "Capacité : %@ → %@ mAh",
    "Health: %@ → %@ %%": "Santé : %@ → %@ %%",
    "Scheduled tasks": "Tâches planifiées",
    "Search": "Rechercher",
    "No results": "Aucun résultat",
]

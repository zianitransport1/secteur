# Ma tournée

Page chauffeur : carte du secteur, rues à faire / faites, suivi GPS.
Lien personnel : `https://zianitransport1.github.io/secteur/?k=CLE_DU_CHAUFFEUR`

## App iPhone « Ziani Transport » (TestFlight)

Le dossier `app/` transforme cette même page en app iPhone. Différences avec la page web :
- le GPS continue **écran verrouillé** (plus besoin de garder l'écran allumé) ;
- au premier lancement, le chauffeur colle son lien personnel, il est ensuite mémorisé.

La page web continue de fonctionner comme avant.

### Mise en place (une seule fois)

1. **App Store Connect** > Apps > « + » > Nouvelle app : plateforme iOS, nom « Ziani Transport »,
   identifiant de lot `com.zianitransport.matournee` (s'il n'apparaît pas dans la liste, le créer dans
   developer.apple.com > Certificates, IDs & Profiles > Identifiers), SKU : `matournee`.
2. **App Store Connect** > Utilisateurs et accès > Intégrations > Clés d'API App Store Connect :
   générer une clé avec le rôle **Admin**, télécharger le fichier `AuthKey_XXXX.p8` (téléchargeable une seule fois),
   noter le **Key ID** et l'**Issuer ID**.
3. **developer.apple.com** > Account > Membership : noter le **Team ID**.
4. **GitHub** > ce dépôt > Settings > Secrets and variables > Actions > New repository secret :
   `APPLE_TEAM_ID`, `ASC_KEY_ID`, `ASC_ISSUER_ID`, `ASC_KEY_P8` (coller tout le contenu du .p8).

### Publier une version

GitHub > Actions > « App iPhone → TestFlight » > Run workflow (≈ 15-20 min),
puis la version apparaît dans TestFlight après le traitement Apple (15-30 min).

### Inviter les chauffeurs

App Store Connect > l'app > TestFlight : créer un groupe de testeurs **externes** et activer le **lien public**,
ou ajouter des testeurs internes. Le chauffeur installe « TestFlight » depuis l'App Store puis ouvre le lien.
Une version TestFlight expire après 90 jours : relancer le workflow pour en publier une nouvelle.

## Page admin

`https://zianitransport1.github.io/secteur/admin.html` : avancement en direct de tous les secteurs de la semaine,
bonus par chauffeur (synchronisé avec la case « Bonus couverture » de Notion) et réouverture d'un secteur clôturé.
Protégée par un code administrateur (demandé à la première ouverture, puis mémorisé sur l'appareil).
Serveur : workflow n8n « Ma tournée — Suivi en direct & admin » (webhook `tournee-suivi`), table « Avancement tournées ».

### Proposition de secteurs (onglet « 📄 Proposition »)

Génère le PDF de proposition envoyé aux chauffeurs, toujours avec la même mise en page (fonction `dessinerPdf` dans `admin.html`,
à ne pas modifier sans accord). Secteurs = bons BD Media de la semaine choisie (workflow n8n « Ma tournée — Propositions (admin) »,
webhook `tournee-proposition`, qui donne aussi le prix maximum officiel du diesel B7 et de l’essence 95 E10 via fuel-prices.eu).
Prix par boîte et code postal de départ tapés à chaque fois ; km et temps de route calculés par Google Maps (Routes API) (départ → dépôt → secteurs → retour)
+ km des rues à livrer de la carte KML de chaque secteur (x 1,2 ; 15 km si pas de carte) ; consommation selon le carburant : diesel 6,5 L/100 km route et 9,5 L/100 km en tournée, essence 7,5 et 12 L/100 km ; temps de distribution à 200 et 150 boîtes/h.

### Adresses à plainte (onglet « ⚠️ Plaintes »)

Capture d'un coach (n'importe quel format) + consigne écrite facultative (ex. « seulement le cadre orange ») + type
(plainte normale, Stadsmagazine, HUBO 1×/mois, ALDI chaque semaine) + date de fin facultative → aperçu classé
(nouvelles, déjà dans l'appli, déjà photographiées cette semaine, mises de côté) → l'admin coche et valide.
Liste triable par secteur ou par chauffeur (chauffeur de la semaine affichée), filtre 📸 / ⚠️, passage 📸 ⇄ ⚠️ par adresse ou par groupe.
Serveur : workflow n8n « Ma tournée — Plaintes, dépôt & temps (beta) » (webhook `tournee-plus`, actions `import` avec `apercu`, `valider`, `statut`, `liste`, `retirer`),
table « Plaintes adresses ». Positions GPS : Google Maps uniquement.

### Fiches de paie (onglet « 💶 Fiche de paie »)

Menu « Sous-traitant » (Shafik / Yousra / Sara) : chacun ne voit que ses chauffeurs, ses totaux et ses prix fixes. C'est un tri, pas un accès protégé.
Section d'un chauffeur = « Sous-traitant attribué » dans Notion Chauffeurs (vide = section Shafik, « À attribuer »).
Prix fixes par section (base + par coach) : table n8n « Prix fixes par sous-traitant », action `prix` du webhook `fiches-paie`. Ils servent à créer les fiches suivantes, jamais à changer une fiche déjà créée.
Chauffeurs de Yousra et Sara : prix de leur section partout ; chauffeurs de Shafik : prix de la section à qui appartient la tournée.

### Recrutement (onglet « 🧲 Recrutement »)

Même tableau que la base Notion « Recrutement » (cartes par étape + liste), pour que Sara et Yousra travaillent dans l'admin sans Notion.
Les fiches restent dans Notion : un changement dans l'admin se voit dans Notion et inversement. Source déduite du début de « Commentaires »
(« Candidature Facebook… », « Candidature Indeed… », sinon formulaire) et affichée en couleur en haut de chaque carte.
Indeed : candidatures envoyées à « Recrutement — Candidatures Indeed → Notion » (webhook `candidatures-indeed-recrutement`), une personne = une fiche (référence Indeed + téléphone). Chargé à l'ouverture de l'onglet et avec ↻, jamais en boucle.
Serveur : workflow n8n « Recrutement — tableau (admin) » (webhook `recrutement-admin`, actions `liste`, `ajouter`, `maj`).
Accès (depuis le 29/12/2026) : c'est l'étape qui décide, plus la case « Déclaré + contrats signés » (simple repère). Test ou Chauffeur actif = fiche Chauffeurs + lien perso ;
Abandon = Statut « Inactif » dans Chauffeurs (lien et bot WhatsApp coupés, historique gardé) ; retour en Test = même lien. Workflow n8n « Recrutement → Chauffeurs (accès selon l'étape) »
(webhooks `recrutement-declare` pour l'automatisation Notion, `recrutement-etape` pour l'admin).
Bouton « 🗺️ Carte » : pastille par code postal, mêmes filtres que le tableau. Positions par Google Maps (Routes API, 12 codes postaux par appel), gardées 30 jours sur l'appareil.
Colonne Chauffeur actif = chauffeurs libres : ceux qui ont un secteur non « Retiré » (Notion) ou donné dans le planning de la semaine sont masqués. Dans Notion : formule « Secteurs actuels » (sans le planning hebdo).
Commentaires : fil sur chaque fiche (bouton « 💬 »), signés Sara / Yousra / Mohamed. Table n8n « Commentaires recrutement », workflow « Recrutement — commentaires (admin) »
(webhook `recrutement-commentaire`) ; aussi écrits sur la fiche Notion si l'intégration Notion « N8n » a le droit de lire et d'insérer des commentaires.
Étapes (depuis le 28/12/2026) : Nouveau → En attente (« À recontacter le ») / Test (« Date de test ») / Abandon, puis Chauffeur actif ou Abandon.
Passer une carte en En attente ou Test ouvre une petite fenêtre qui demande la date. La pastille du menu compte aussi les rappels et tests échus.

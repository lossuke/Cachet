# Écrans et fichiers Swift

Les cinq onglets principaux donnent accès à la sélection éditoriale, à la carte, à l’agenda, aux favoris et au profil. La fiche galerie et le parcours des favoris complètent la visite. Le formulaire et l’atelier permettent de tester le cycle d’une demande jusqu’à sa confirmation.

| Page Swift | Fonction et interactions | Communication |
| --- | --- | --- |
| [ContentView.swift](../app_gallery/ContentView.swift) | Hôte de navigation et barre des cinq onglets. Les changements d’onglet se fondent sur le fond noir. | Conserve le chemin de navigation. Résout un identifiant de galerie au moment d’ouvrir une fiche. Transmet la langue aux contrôles système et présente les erreurs du store. |
| [ProfileView.swift](../app_gallery/Screens/ProfileView.swift) | Connexion et création d’un compte visiteur par e-mail et mot de passe. Une fois connecté, le visiteur retrouve son adresse, ses favoris et la déconnexion. | Ouvre le carnet du compte sur cet appareil. La déconnexion rétablit le carnet invité. |
| [DiscoverView.swift](../app_gallery/Screens/DiscoverView.swift) | Présente l’exposition mise en avant, son cachet daté et les autres galeries. La loupe cherche dans les noms, quartiers, artistes, disciplines et titres. Le menu des disciplines se combine avec les quartiers. | Filtre les galeries du store. Le premier résultat prend le grand format. Les filtres de quartier et de discipline sont conservés par scène. Un balayage vers le bas demande une actualisation du catalogue. |
| [ParisMapView.swift](../app_gallery/Screens/ParisMapView.swift) | Affiche Paris en cartographie sombre. Zoom, déplacement, recherche et recentrage sont disponibles. Le cercle rouge et la vignette désignent la galerie sélectionnée. | MapKit reçoit les coordonnées des galeries. Le bouton de localisation demande une mesure ponctuelle, sélectionne la plus proche et indique la distance à vol d’oiseau. La vignette ouvre la fiche. |
| [GalleryDetailView.swift](../app_gallery/Screens/GalleryDetailView.swift) | Réunit l’image, l’artiste, les horaires, l’adresse, les langues parlées et l’exposition. Propose signet, suivi d’artiste, cachet de visite, rappels, lettre et visite privée. | Les modifications du carnet passent par le store. La fiche confie le guidage à Plans et les rappels à iOS. Elle présente le formulaire adapté à l’action. |
| [AgendaView.swift](../app_gallery/Screens/AgendaView.swift) | Assemble les événements et les demandes privées, les trie par date et les groupe à l’écran par mois. Un tap sur une entrée ouvre la galerie. | La sélection personnelle conserve les galeries ou artistes suivis et les demandes de visite. Les changements de statut de l’atelier se répercutent sur le libellé. |
| [FavoritesView.swift](../app_gallery/Screens/FavoritesView.swift) | Regroupe les galeries enregistrées, les artistes suivis et les visites tamponnées. Un carnet vide propose un retour à Découvrir. | Résout les identifiants du carnet dans l’édition courante. L’ordre des galeries alimente le parcours. Les visites sont classées de la plus récente à la plus ancienne. |
| [WalkView.swift](../app_gallery/Screens/WalkView.swift) | Numérote les étapes du parcours et affiche leurs adresses. La flèche à droite d’une étape la fait remonter d’un rang. | Modifie l’ordre des favoris dans le carnet. Chaque étape ouvre sa fiche ou demande à Plans un itinéraire piéton vers sa destination. |
| [GalleryFormView.swift](../app_gallery/Screens/GalleryFormView.swift) | Feuillet de demande de visite ou d’inscription à la lettre. Les créneaux de trente minutes suivent le calendrier de Paris. Une demande active peut être consultée ou annulée. | Vérifie à la validation le créneau ou l’accord associé au courriel. Enregistre dans le carnet local, puis ferme le feuillet après succès. |
| [StudioView.swift](../app_gallery/Screens/StudioView.swift) | Atelier accessible par le logo Cachet. Le sélecteur choisit la galerie dont on consulte les demandes, les visites tamponnées et les inscriptions. | Lit le même carnet que le visiteur. Confirmer ou décliner met à jour une demande en attente. Les compteurs correspondent aux choix du visiteur sur l’appareil de démonstration. |

## Fichiers partagés

| Fichier | Responsabilité |
| --- | --- |
| [app_galleryApp.swift](../app_gallery/app_galleryApp.swift) | Point d’entrée iOS. Crée le store partagé entre les fenêtres et l’injecte dans la hiérarchie SwiftUI. |
| [Catalog.swift](../app_gallery/Models/Catalog.swift) | Décrit les galeries, le carnet, les demandes, les abonnements et les textes bilingues. Valide le catalogue et centralise les calculs d’ouverture à Paris. |
| [GalleryStore.swift](../app_gallery/Services/GalleryStore.swift) | Charge l’édition et le carnet, publie les modifications après écriture et gère le rafraîchissement HTTPS facultatif. |
| [ParisLocation.swift](../app_gallery/Services/ParisLocation.swift) | Demande l’autorisation de localisation à l’usage, reçoit une position et calcule les distances. La fonction de guidage construit la destination pour Plans. |
| [ExhibitionReminder.swift](../app_gallery/Services/ExhibitionReminder.swift) | Interroge les rappels iOS, les programme ou les retire au moyen d’un identifiant stable par galerie et par échéance. |
| [Editorial.swift](../app_gallery/Design/Editorial.swift) | Définit les couleurs, polices, coutures, monogramme, sceaux de date et d’arrondissement, photographies, boutons et rangées communes. |
| [GalleryMap.swift](../app_gallery/Design/GalleryMap.swift) | Partage le fond MapKit désaturé et ses repères entre Carte et Parcours. Projette le sceau rouge à la position géographique sélectionnée pendant les gestes. |
| [VisitSeal.swift](../app_gallery/Design/VisitSeal.swift) | Dessine l’empreinte datée de visite en deux moitiés et anime la fissure. Adapte le mouvement au réglage d’accessibilité. |

## Modifier une galerie

Le [catalogue embarqué](../app_gallery/Resources/catalogue.json) contient les textes français et anglais, les dates, les heures d’ouverture, les coordonnées et le nom de l’image. Conserver son identifiant lors d’une correction permet aux favoris et aux rendez-vous existants de retrouver la fiche. Les images sont rangées dans le [catalogue de ressources Xcode](../app_gallery/Assets.xcassets).

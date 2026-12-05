# Cachet · Guide du prototype iOS

Cachet invite à découvrir six galeries parisiennes, à en garder une trace et à composer une promenade. Les galeries, les artistes, les expositions et les rendez-vous de cette édition sont fictifs. Les coordonnées placent les étapes dans de véritables quartiers de Paris.

[Voir les six écrans capturés sur iPhone](../Apercus/Cachet.jpg)

## Lancer l’application

1. Ouvrir [le projet Xcode](../app_gallery.xcodeproj).
2. Sélectionner le schéma `app_gallery` et un simulateur iPhone, puis lancer avec **⌘R**.
3. Depuis **Découvrir**, ouvrir *Lignes de fuite*. Le signet en haut à droite ajoute la galerie aux favoris.

Le projet utilise le format Xcode 27.2 fourni dans le dépôt. La cible minimale est iOS 17. Les polices, les images et le catalogue sont embarqués. La carte charge le fond Apple Plans dès que le réseau est accessible. Le lancement sur simulateur fonctionne sans compte applicatif ni clé cartographique.

## Essayer le parcours en quelques minutes

| Geste | Résultat à observer |
| --- | --- |
| Ouvrir **Profil → Créer un compte**, puis se déconnecter et se reconnecter | Le compte possède son propre carnet sur cet appareil. La connexion est conservée à la réouverture de Cachet. La déconnexion ramène au carnet invité. |
| Choisir **Le Marais**, puis ouvrir la fiche de la galerie | Le quartier, l’adresse, les horaires et la date de fin correspondent à la sélection. |
| Toucher le signet puis **Planifier la visite** | Le formulaire propose des créneaux futurs pendant les heures d’ouverture parisiennes. |
| Enregistrer la demande, revenir et toucher le logo **Cachet** | Le menu donne accès à **Espace galeriste · démo**. Le galeriste peut confirmer ou décliner la demande pour sa galerie. |
| Ouvrir **Agenda** puis **Mon carnet** via le sélecteur de programme | La visite personnelle apparaît avec sa date et son statut. Les flèches changent le mois. |
| Ouvrir **Carte**, chercher « Matignon », choisir Galerie Voss puis toucher sa vignette | La caméra se rapproche de la galerie. La vignette ouvre la même fiche que Découvrir. |
| Enregistrer deux galeries, puis ouvrir **Favoris → Planifier un parcours** | Les étapes apparaissent sur la carte. La flèche remonte une étape. **Rejoindre à pied** ouvre Plans. |
| Dans une fiche, suivre l’artiste, tamponner la visite ou ouvrir **Lettre de la galerie** | Le carnet reflète les choix. L’inscription demande une adresse et un accord explicite pour cette galerie. Un nouvel appui permet le retrait. |
| Basculer sur **EN**, fermer puis rouvrir l’app | Les fiches, la langue et les choix du carnet sont conservés. |

Les confirmations de visite et les inscriptions se font sur cet appareil. Les deux formulaires indiquent ce fonctionnement avant validation. Les rappels, lorsqu’ils sont autorisés, sont de véritables notifications locales iOS.

## Lire la documentation

- [Écrans et fichiers Swift](ecrans.md) décrit chaque page, ses entrées, les actions disponibles et la destination des données.
- [Architecture logicielle](architecture.md) suit les communications entre vues, carnet, système de fichiers, carte et services iOS.
- [Échanges et contrat d’API](api.md) décrit la lecture HTTPS facultative déjà implémentée et les routes envisagées pour un futur serveur.
- [Direction artistique](direction-artistique.md) relie les choix d’interface, les photographies illustratives, les polices et les mouvements aux ressources fournies.

## Vérification de cette édition

La compilation Debug a été exécutée sur simulateur iPhone 18 Pro sous iOS 27.2 et la compilation Release pour la cible iPhone, sans signature. Deux scénarios d’interface ont vérifié le consentement, son retrait, le cachet de visite, les favoris, le parcours, le passage au calendrier, la recherche cartographique, le changement de langue et la confirmation d’une demande par le galeriste. Un contrôle du modèle couvre les heures d’ouverture parisiennes en hiver et en été, les identifiants dupliqués et le rejet d’une version de catalogue incompatible.

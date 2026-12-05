# Architecture logicielle de Cachet

Cachet est une application SwiftUI native. Un `GalleryStore` observable, créé au démarrage, fournit le catalogue et le carnet à toutes les pages. Le simulateur exécute les deux points de vue, visiteur et galeriste, sur le même appareil. La logique du carnet reste testable hors connexion.

```mermaid
flowchart TD
    App[app_galleryApp] --> Store[GalleryStore observable]
    App --> Root[ContentView et NavigationStack]
    Root --> Main[Découvrir · Carte · Agenda · Favoris · Profil]
    Root --> Details[Fiche galerie · Parcours · Espace galeriste]
    Details --> Forms[Formulaire de visite ou de consentement]
    Main <--> Store
    Details <--> Store
    Forms --> Store
    Bundle[catalogue.json et images embarquées] --> Store
    Store <--> Journal[Carnet du visiteur actif]
    Store --> Accounts[Trousseau iOS · comptes locaux]
    Store <--> Cache[catalogue-v1.json]
    Store -->|GET HTTPS facultatif| Feed[Catalogue distant configuré]
    Main -->|Carte| Map[MapKit · fond de Paris]
    Main -->|À proximité| Location[Core Location]
    Details -->|Étapes et guidage| Plans[MapKit et app Plans]
    Details -->|Rappel choisi| UN[UserNotifications]
```

## Démarrage et lecture

1. Le store prépare `Application Support/Cachet/` dans le conteneur de l’app. Il restaure la session depuis `session-v1.json` et ouvre le carnet correspondant. Un visiteur invité retrouve le carnet historique.
2. Il ouvre le dernier catalogue local valide. À défaut, il décode le JSON distribué dans le bundle. `Catalog.read` contrôle la version, les identifiants uniques, les coordonnées et les plages de dates et d’ouverture.
3. SwiftUI affiche immédiatement Découvrir. Si `GalleryCatalogURL` contient une adresse HTTPS, une tâche tente d’actualiser l’édition. Une erreur de réseau, de format ou d’écriture laisse l’édition déjà affichée disponible.
4. L’utilisateur choisit le français ou l’anglais. Les textes du catalogue embarquent les deux versions. Le choix est conservé dans le carnet. Les calculs de rendez-vous et les dates affichées utilisent `Europe/Paris`.

## Une demande de visite de bout en bout

```mermaid
sequenceDiagram
    actor V as Visiteur
    participant F as GalleryFormView
    participant S as GalleryStore
    participant D as Fichier du carnet
    participant G as StudioView
    participant A as AgendaView
    V->>F: Choisit une date et un créneau
    F->>F: Vérifie horaires, date future, demande active
    F->>S: Ajoute une VisitRequest avec UUID
    S->>D: Écrit une copie complète de façon atomique
    D-->>S: Écriture réussie
    S-->>F: Publie le carnet et ferme le feuillet
    S-->>A: Affiche la demande en attente
    G->>S: Confirme ou décline cette demande
    S->>D: Persiste la réponse
    S-->>A: Affiche le nouveau statut
```

Un refus permet une nouvelle demande. Une demande future en attente ou confirmée peut être annulée depuis la fiche. L’atelier sélectionne la galerie avant d’appliquer sa décision. Une demande est identifiée par son UUID, ce qui évite de modifier une autre ligne lorsque l’agenda est retrié.

## Stockage et responsabilités

| Donnée | Support et durée | Consommateurs |
| --- | --- | --- |
| Noms, adresses, coordonnées, artistes, expositions, horaires | JSON public livré dans l’app et éventuel cache d’une édition distante | Tous les écrans de découverte |
| Compte visiteur local | Le trousseau iOS conserve l’identifiant du compte, le sel aléatoire et le vérificateur PBKDF2-HMAC-SHA256. L’adresse normalisée sert à retrouver le compte. | Inscription et connexion sur cet appareil |
| Signets ordonnés, artistes suivis, langue | `carnet-v1.json` pour le visiteur invité, `carnet-<UUID>.json` pour chaque compte | Fiche, favoris, parcours, agenda |
| Cachet daté par galerie | Même carnet, une entrée par galerie pour ce visiteur | Fiche, visites tamponnées, compteur de l’atelier |
| Consentement | Courriel et date de consentement associés à l’identifiant de galerie. Le retrait supprime l’entrée locale | Formulaire, fiche et inscription datée dans l’atelier local |
| Demande de visite | UUID, identifiant de galerie, date et statut | Formulaire, agenda et atelier |
| Position de l’appareil | Mémoire de la page Carte après autorisation et demande explicite | Calcul local de la galerie la plus proche |
| Rappels | Requêtes conservées et délivrées par iOS | Fiche galerie et centre de notifications |

Le dossier du carnet est exclu de la sauvegarde système. Le store applique chaque modification à une copie du carnet, écrit avec les options `.atomic` et `.completeFileProtection`, puis publie la copie aux vues. Les onglets partagent cette instance, de même que les fenêtres iPad. L’utilisateur voit une erreur en cas d’échec de sauvegarde.

## Carte, distances et itinéraires

La carte native utilise le style standard sombre et atténué. Cachet fournit les annotations, la recherche locale et le cadrage de Paris. MapKit gère les données du fond, les gestes, l’échelle et l’attribution. L’intégration utilise le SDK iOS sans clé, abonnement cartographique tiers ou serveur de tuiles à exploiter. L’affichage du fond dépend du réseau et du cache d’Apple. [MapKit pour SwiftUI](https://developer.apple.com/documentation/mapkit/mapkit-for-swiftui) · [Style cartographique atténué](https://developer.apple.com/documentation/mapkit/mapstyle/standardemphasis/muted)

Le bouton de proximité appelle Core Location une fois. L’app compare les coordonnées avec celles des six galeries et affiche une distance à vol d’oiseau. En cas de refus, la recherche et la carte restent utilisables. **Itinéraire à pied** transmet une destination géographique à Plans, qui calcule le chemin et sa durée. Le parcours des favoris mémorise l’ordre choisi à la main. [Ouvrir une destination dans Plans](https://developer.apple.com/documentation/mapkit/mkmapitem/openinmaps(launchoptions:))

## Rappels et services distants

La fiche peut programmer un rappel une heure avant l’événement ou un jour avant la clôture. L’app demande la permission lors de l’activation. Elle utilise un identifiant par galerie et échéance pour retrouver le rappel après redémarrage. Les rappels devenus trop proches pour respecter le délai ne sont plus proposés.

Le seul échange HTTP métier implémenté est la lecture facultative d’un catalogue public. Les confirmations, les consentements et les compteurs restent locaux pour cette version. Les notifications push distantes, la diffusion de lettres, l’authentification des galeristes et la synchronisation multi-appareils relèvent de l’intégration serveur détaillée dans [le contrat d’API](api.md).

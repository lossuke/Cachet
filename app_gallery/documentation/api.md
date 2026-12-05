# Échanges et contrat d’API

Le prototype livré fonctionne avec le catalogue embarqué et un carnet personnel local. La lecture d’un catalogue HTTPS est déjà implémentée et désactivée par défaut. Les routes de réservation et d’inscription ci-dessous décrivent un futur service à développer.

## Lecture de catalogue disponible aujourd’hui

Dans [AppInfo.plist](../AppInfo.plist), `GalleryCatalogURL` accepte l’adresse HTTPS **complète** de la ressource à lire. Une chaîne vide conserve le fonctionnement autonome. Un hébergement statique peut servir le [catalogue de référence](../app_gallery/Resources/catalogue.json) tel quel.

| Paramètre | Comportement de l’app |
| --- | --- |
| Déclenchement | Au démarrage de la racine ou par tirage vers le bas dans Découvrir. Un verrou en mémoire évite les requêtes simultanées. |
| Requête | `GET <GalleryCatalogURL>`, sans corps, avec `Accept: application/json`. |
| Authentification | Ressource publique. Le client ne joint ni identifiant du visiteur, ni courriel, ni position. |
| Réponse attendue | `200 OK` et un document JSON contenant `version: 1` et un tableau non vide `galleries`. |
| Validation | Décodage de toutes les galeries, unicité des identifiants, dates ISO 8601, horaires, jours et coordonnées valides. |
| Persistance | Écriture atomique de l’édition complète avant publication en mémoire. Au prochain lancement, lecture du cache puis repli sur le bundle si nécessaire. |
| Erreurs | Délai de requête de 12 secondes. Un statut inattendu, un échec réseau, un format incompatible ou une écriture impossible conserve l’édition courante. L’interface permet de réessayer. |

### Schéma d’une galerie

| Champs | Format |
| --- | --- |
| `id`, `name`, `area`, `address`, `artist`, `image` | Chaînes. `id` reste stable entre éditions. `image` désigne une ressource du catalogue Xcode, par exemple `art-roux`. Une image inconnue affiche le monogramme. |
| `district`, `latitude`, `longitude` | Arrondissement de 1 à 20, puis coordonnées décimales en degrés. |
| `discipline`, `exhibition`, `introduction`, `event` | Objets bilingues de la forme `{"fr":"Sculpture","en":"Sculpture"}`. |
| `languages` | Codes de langues parlées sur place, par exemple `["FR","EN"]`. |
| `weekdays`, `opens`, `closes` | Jours selon la convention Calendar, de dimanche = 1 à samedi = 7. Ouverture et fermeture en minutes depuis minuit, heure de Paris. |
| `opening`, `ending` | Dates ISO 8601 avec fuseau. La première désigne l’événement de l’agenda, la seconde la clôture de l’exposition. |

Le fichier de référence est un exemple complet de réponse avec six entrées. Le modèle actuel associe une exposition et un événement à chaque galerie. Une évolution vers plusieurs expositions simultanées pourra introduire des identifiants d’exposition et d’événement dans une nouvelle version du schéma.

## Échanges avec iOS

| Action dans Cachet | Appel | Effet |
| --- | --- | --- |
| Ouvrir Carte ou Mon parcours | `Map` et annotations SwiftUI | MapKit gère le fond et son chargement. Les recherches de galeries sont locales au catalogue. |
| Toucher le bouton de proximité | `requestWhenInUseAuthorization()`, puis `requestLocation()` lorsque l’accès est accordé | Comparaison des distances en mémoire. |
| Choisir un itinéraire | `MKMapItem.openInMaps` avec le mode piéton | Passage de la destination à Plans. |
| Activer ou désactiver un rappel | `UNUserNotificationCenter` | Demande de permission puis ajout ou retrait d’un déclencheur daté. Aucun serveur push n’intervient dans le prototype. |

## Contrat proposé pour la version connectée

Préfixe proposé `/v1`. Le catalogue est public. Les autres ressources dépendent de la session du visiteur ou du rôle de gestionnaire d’une galerie. Le serveur déduit l’identité de la session et vérifie à chaque accès la propriété de la ressource. Les dates du service sont ISO 8601 avec fuseau. Le client conserve un instant absolu et présente les horaires à Paris.

| Méthode et route proposées | Rôle | Requête et résultat attendus |
| --- | --- | --- |
| `GET /v1/catalogue` | Public | Retourne le schéma déjà accepté par le client. Cette URL pourra être passée directement à `GalleryCatalogURL`. |
| `GET /v1/me/journal` | Visiteur | Retourne favoris ordonnés, artistes suivis, visites et demandes du compte. |
| `PUT /v1/me/favorites` | Visiteur | Reçoit la liste ordonnée `galleryIds`. Retourne la version du carnet, utilisée par le client pour détecter une modification concurrente. |
| `PUT` ou `DELETE /v1/me/artists/{artistId}` | Visiteur | Suit ou quitte un artiste. La version connectée introduit un identifiant d’artiste stable. |
| `PUT` ou `DELETE /v1/me/visits/{galleryId}` | Visiteur | Enregistre ou retire le cachet d’une visite. Une visite confirmée produit un seul décompte par visiteur et galerie selon la règle actuelle. |
| `GET /v1/galleries/{id}/slots?date=2026-12-04` | Visiteur | Liste des créneaux disponibles à Paris pour le jour demandé. |
| `POST /v1/appointments` | Visiteur | Crée une demande en attente. Répond `201` avec son identifiant, la galerie, la date et le statut. |
| `DELETE /v1/appointments/{id}` | Visiteur propriétaire | Annule la demande et répond `204`. |
| `PUT /v1/me/subscriptions/{galleryId}` | Visiteur | Reçoit le courriel, la version du texte de consentement et l’accord explicite. Le serveur horodate l’accord et renvoie son état. |
| `DELETE /v1/me/subscriptions/{galleryId}` | Visiteur | Retire le consentement de cette galerie et demande la désinscription au prestataire de diffusion. |
| `GET /v1/galleries/{id}/appointments` | Gestionnaire autorisé | Liste les demandes de sa galerie. |
| `PATCH /v1/appointments/{id}` | Gestionnaire autorisé | Accepte `confirmed` ou `declined` pour une demande en attente. Retourne la décision enregistrée. |
| `GET /v1/galleries/{id}/metrics` | Gestionnaire autorisé | Retourne les nombres agrégés de visiteurs, d’inscrits consentants et de demandes pour sa galerie. |

### Exemple de réservation future

```http
POST /v1/appointments HTTP/1.1
Authorization: Bearer <session-visiteur>
Content-Type: application/json
Idempotency-Key: <uuid-de-la-demande>

{"galleryId":"roux","startsAt":"2026-12-04T14:00:00+01:00"}
```

```json
{
  "id": "7c11234d-63ee-47d0-a218-dbecf6bb149b",
  "galleryId": "roux",
  "startsAt": "2026-12-04T13:00:00Z",
  "status": "requested"
}
```

Le serveur vérifiera le créneau au moment de l’écriture. Une nouvelle tentative munie de la même clé retrouvera la demande initiale. Un conflit entre deux demandes incompatibles renverra `409` et invitera le client à relire les disponibilités. Une date ou un consentement invalide renverra `422`. Une session expirée renverra `401` et un accès hors de la galerie autorisée `403`.

### Branchement dans le code

L’intégration des écritures se situe entre les actions du formulaire ou de l’atelier et la publication de la nouvelle valeur dans le store. La version connectée devra représenter l’attente de réponse, l’échec et la confirmation serveur. Le carnet local pourra conserver la dernière réponse acceptée. L’écran d’atelier de démonstration devra être remplacé par un accès authentifié avant l’usage sur des données réelles.

# Direction artistique

Le brief retient **Cachet**. La planche *Concept et logo* fournit le monogramme géométrique cerclé. La planche *Système visuel* précise les valeurs du noir cuir, du béton et du rouge. Le moodboard inspire les matières et la lumière. Les maquettes Découvrir, Carte, Fiche galerie, Agenda et Favoris déterminent les hiérarchies et les interactions de base. Le bouton « Planifier un parcours » de la maquette Favoris mène à une sixième vue dédiée.

## Mise en page

| Élément de référence | Traduction dans l’app |
| --- | --- |
| Noir cuir `#0B0B0B`, béton sombre `#1F1E1C`, béton clair `#B9B5AC`, craie `#E9E6DF` | Fonds sombres, marges généreuses, boutons et photographies rectangulaires. |
| Rouge cachet `#B5231C` | Date d’événement, galerie sélectionnée, action principale et empreinte de visite. |
| Cormorant Garamond | Titres éditoriaux, noms des galeries et italiques des expositions. |
| Inter | Textes de lecture et commandes. |
| IBM Plex Mono | Cartels, arrondissements, dates, légendes et signature Cachet. |
| Couture visible | Trait fin discontinu entre les entrées de liste et autour de la vignette de carte. |

Les trois familles sont embarquées avec leurs licences dans [Resources/Fonts](../app_gallery/Resources/Fonts). Les polices s’adaptent à la taille de texte système. Les commandes importantes portent des libellés d’accessibilité en français et en anglais.

## Photographies illustratives

Les six images ont été créées avec l’outil intégré ImageGen comme une planche photographique cohérente, puis découpées en six ressources pour Xcode. Elles illustrent les galeries fictives de l’édition. La maquette reste interactive grâce aux textes, aux boutons, aux dates et aux cachets dessinés en SwiftUI. Les ressources finales sont dans [Assets.xcassets](../app_gallery/Assets.xcassets).

| Ressource | Sujet |
| --- | --- |
| `art-roux` | Deux plans noirs et gris devant le béton clair, traduction photographique de la composition de la fiche d’origine. |
| `art-maurel` | Ruban d’acier patiné posé sur la pierre. |
| `art-voss` | Escalier et ombre diagonale en lumière naturelle. |
| `art-seuil` | Toile abstraite au cercle ivoire. |
| `art-trame` | Relief de fibres et d’argile. |
| `art-orbe` | Volumes en travertin, dont un bloc percé. |

<details>
<summary>Consigne de génération de la planche</summary>

One photographic contact sheet for a Parisian fine art exhibition guide, 3 equal columns × 2 equal rows of landscape photographs, overall canvas landscape around 2:1, zero margins, no gutters, no lettering or numbers, no branding. Each cell is an exquisite, convincing, tactile gallery installation photograph. Top left is the MAIN image: strong front view of two intersecting large canvas paintings like the geometric mockup, tall ink-black rectangle behind a shorter grey square, on a sunlit pale warm brut concrete wall, beautiful hard side shadows, generous space around shapes, no people. Top middle: an abstract curved black patinated steel ribbon standing on limestone in a gallery, dynamic sculptural silhouette with negative space. Top right: sunlit empty modernist stone staircase and angular shadows, an architectural fine art photograph. Bottom left: elegant restrained abstract modern painting on linen with a large soft ivory circle and black gesture, hanging on warm grey wall. Bottom middle: extreme tactile woven ochre-brown fibre and clay relief on wall. Bottom right: two pale sculpted travertine volumes, one pierced by a round opening, on a dark gallery floor. Tight art direction, warm off-whites, concrete, inky shadows, soft grain, quiet luxury. All six cells must align edge-to-edge in exactly the grid and stand alone as editorial art photographs. Absolutely no UI, frames around the photos, text or labels.

</details>

## Mouvement

Les changements d’onglet associent un fondu de 270 ms à un déplacement de quatre points. L’ouverture de la fiche suit la navigation native iOS. Les formulaires se déploient en feuillets. Lors d’une visite tamponnée, les deux moitiés de l’empreinte s’écartent brièvement puis se rejoignent, avec un retour haptique léger. Le réglage **Réduire les animations** conserve les fondus courts, une empreinte fixe et un recadrage immédiat de la carte.

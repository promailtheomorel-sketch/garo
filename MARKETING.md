# Placio : dossier marketing

> **Le bon parking, au bon prix, avant même d'arriver.**

## 1. Le nom et le logo

**Placio** = *place* (de parking) + *-io*, une terminaison courte et internationale. Le nom :
- se prononce de la même façon en français, anglais, espagnol, italien et allemand, ce qui sert la cible européenne ;
- évoque directement « la place » sans être un mot générique (donc déposable) ;
- est court (6 lettres) et facile à taper dans un moteur de recherche ou un store.

**Logo** : une épingle de carte (navigation) qui contient une place de parking jaune marquée « P ».
- Bleu électrique `#3A5BFF` : confiance, techno, bien visible sur un écran de voiture.
- Jaune soleil `#FFC83D` : la couleur des panneaux et du marquage au sol, qui attire l'œil sur le « bon choix ».
- Marine `#0D1330` pour le texte, vert `#12B886` pour « Gratuit ».

> **À faire avant tout investissement** : vérifier que le nom est libre sur
> [INPI](https://data.inpi.fr) (France) et [EUIPO](https://euipo.europa.eu/eSearch) (classes 9, 39 et 42),
> puis réserver les domaines (placio.app, placio.fr, placio.eu) et les comptes @placio sur les réseaux sociaux.
> Si le nom est pris, garder le logo et le positionnement : seul le mot change.

## 2. Positionnement

| | Waze / Google Maps | Apps de réservation (Onepark, Zenpark, Yespark) | Leboncoin | **Placio** |
|---|---|---|---|---|
| Tous les parkings autour (publics, privés, rue, gratuits) | partiel | non, seulement leurs partenaires | non | **oui** |
| Prix comparés pour *ma* durée | non | leurs parkings seulement | non | **oui** |
| Mode moto | non | rare | non | **oui** |
| Places et box de particuliers | non | oui, avec une commission de 20 à 30 % | oui, perdus dans le reste | **oui, sans commission** |
| Sans compte | oui | non | non | **oui** |

**Promesse unique** : la seule carte qui réunit *tous* les parkings et *toutes* les places à louer,
avec un prix comparable, puis te lance dans Google Maps en un tap.

## 3. Cibles (personas)

1. **Léa, 34 ans, cadre en ville** : elle va en voiture à des rendez-vous dans des quartiers qu'elle ne connaît pas. Elle déteste tourner 15 minutes.
   → Message : *« Arrive, gare-toi, c'est tout. »*
2. **Karim, 27 ans, motard** : il ne sait jamais où mettre sa moto légalement.
   → Message : *« Enfin une app qui pense aux deux-roues. »*
3. **Michel, 61 ans, propriétaire d'un box inoccupé** : il ne veut ni commission, ni plateforme compliquée.
   → Message : *« 4,90 € et ta place est vue par tous les conducteurs du quartier. »*
4. **Pros** (parkings indépendants, hôtels, garages, syndics, agences immobilières) qui ont des places vides en journée.
   → Message : *« Remplissez vos places vides. 14,90 €/mois, 0 % de commission. »*
5. **Touristes européens** en road trip : prix affichés dans la devise locale et comparés en euros.

## 4. Modèle économique et prix

**Gratuit pour les conducteurs** : c'est le volume de conducteurs qui donne de la valeur aux annonces.

| Offre | Prix TTC | Pourquoi ce prix |
|---|---|---|
| Annonce particulier | **4,90 € / 60 jours** | Moins cher qu'un ticket de parking : un particulier peut payer sans réfléchir. Leboncoin est gratuit, mais l'annonce y est noyée et la mise en avant y coûte environ 35 € pour 30 jours. Une place louée rapporte en moyenne 50 à 150 €/mois en ville, donc l'annonce est remboursée dès le premier jour de location. |
| Annonce pro | **14,90 € / mois / annonce** | Zenpark et Yespark prennent environ 20 à 30 % de commission. Pour une place à 100 €/mois, cela fait 20 à 30 € : 14,90 € fixe reste donc moins cher pour un pro, et prévisible. |
| Boost 24 h | **2,90 €** | Achat d'impulsion (« je veux louer ce week-end »). |
| Boost 5 jours | **9,90 €** | Meilleur rapport prix / visibilité : c'est l'offre à pousser. |
| Boost 30 jours | **29,90 €** | Moins cher que la mise en avant Leboncoin (environ 35 €), avec une audience 100 % ciblée parking. |

**Rentabilité** :
- Frais Stripe : environ 1,5 % + 0,25 € par paiement, donc environ 4,58 € nets sur 4,90 €.
- Coûts fixes : quasi nuls au départ. Pages GitHub gratuit, Supabase gratuit jusqu'à 500 Mo, cartes OpenFreeMap gratuites. Prévoir un nom de domaine (~15 €/an) et Supabase Pro (25 $/mois) au-delà de quelques milliers d'annonces.
- **Objectif 1 an (une ville pilote, puis 5 villes)** :
  - 400 annonces particuliers actives (renouvelées tous les 60 jours) : environ 900 €/mois ;
  - 60 annonces pro : environ 890 €/mois ;
  - 15 % des annonces boostées (panier moyen de 9,90 €) : environ 650 €/mois ;
  - **total d'environ 2 400 €/mois** pour moins de 50 €/mois de coûts.
- Plus tard : abonnement « Placio+ » pour les conducteurs (alertes de fin de stationnement, places libres en temps réel, historique), à 2,99 €/mois. Et affiliation avec les parkings qui ont une réservation en ligne (commission de 5 à 10 %).

## 5. Plan de lancement (90 jours)

**Semaines 1 et 2 : préparer**
- Vérifier le nom (voir ci-dessus), créer les comptes Instagram, TikTok et LinkedIn @placio.
- Activer les paiements (Supabase et Stripe, voir README) et les pages légales (section 8).
- Choisir **une ville pilote** (Lyon, par exemple, déjà bien couverte par les données).

**Semaines 3 à 6 : amorcer l'offre (les annonces)**
- Offrir la première annonce aux 100 premiers propriétaires (code promo Stripe `LANCEMENT`).
- Démarcher les syndics et les agences immobilières de la ville : une affiche A4 avec un QR code dans les halls d'immeubles (« Votre place est vide ? Louez-la »).
- Republier gratuitement, avec leur accord, les annonces de places trouvées sur les groupes Facebook locaux.

**Semaines 5 à 12 : faire venir les conducteurs**
- TikTok et Reels : la série « 15 minutes pour se garer ? » (avant / après avec Placio, filmé en ville).
- Groupes et forums motards (Facebook, Reddit r/motocyclettes, forums Repaire des Motards) pour le mode moto.
- Partenariats avec des salles de concert, des stades et des hôpitaux : « Comment venir » renvoie vers Placio.
- Relations presse : la presse locale (Le Progrès, Lyon Mag, actu.fr) adore les « applis made in ici ».

## 6. Contenus prêts à publier

**Bio Instagram et TikTok**
> Le bon parking, au bon prix 🅿️ Tous les parkings + les prix, en 1 tap. Gratuit, toute l'Europe. 👇

**Post de lancement**
> Tu tournes encore 15 minutes pour te garer ? 😤
> Placio te montre TOUS les parkings autour de ta destination, avec le prix pour ta durée, et t'y emmène direct dans Google Maps.
> ✅ Gratuit ✅ Sans compte ✅ Voiture et moto ✅ Partout en Europe
> 👉 lien en bio

**Post propriétaires**
> Ta place de parking dort pendant que tu bosses ? 💤
> Mets-la sur Placio : 4,90 € pour 60 jours, 0 % de commission, des conducteurs du quartier te contactent directement.

**Idées de vidéos courtes**
1. « Combien coûte VRAIMENT 2 h de parking à [ville] ? » (comparatif de 3 parkings dans l'app).
2. « Le parking gratuit que personne ne connaît » (filtre Gratuit).
3. « Motards : arrêtez de vous garer sur le trottoir » (mode moto).
4. « J'ai loué mon box 120 €/mois avec une annonce à 4,90 € » (témoignage d'un propriétaire).

**Description pour un store (si l'app est un jour publiée sur l'App Store ou Google Play)**
> Placio trouve le meilleur parking autour de ta destination, en voiture comme à moto.
> • Tous les parkings : souterrains, en surface, de rue, gratuits et places à louer
> • Prix pour ta durée : tarifs officiels, prix signalés par la communauté, fourchettes estimées
> • Meilleur choix automatique selon le prix, la distance, les places et les horaires
> • Itinéraire en un tap vers Google Maps ou Waze
> • Minuteur « Garé ici » et retour à pied jusqu'à ta voiture
> • Mode nuit, carte 3D, toute l'Europe
> Propriétaire ? Publie ta place ou ton box, sans commission.

## 7. Référencement (SEO)

- Page `decouvrir.html` : titre, description et balises Open Graph en place, avec l'image de partage `assets/og.png`.
- Ensuite, des pages par ville (« Parking pas cher à Lyon », « Parking gratuit Lyon Part-Dieu », « Parking moto Paris ») : ce sont les recherches réelles des conducteurs.
- Un petit blog : « Combien coûte un parking à… », « Louer sa place de parking : le guide », « Stationnement moto : les règles ».

## 8. Obligations légales (avant d'encaisser le premier euro)

- **Statut** : micro-entreprise au minimum (SIRET), avec la TVA en franchise jusqu'au seuil.
- **Mentions légales** : éditeur, hébergeur (GitHub, Supabase), contact.
- **CGV et CGU** : prix, durée, absence de remboursement une fois l'annonce en ligne, modération, responsabilité limitée (Placio met en relation et n'est pas partie à la location). Le droit de rétractation de 14 jours peut être écarté pour un service pleinement exécuté, avec l'accord explicite du client : ajouter une case à cocher.
- **Données personnelles (RGPD)** : politique de confidentialité, et pas de stockage du numéro de téléphone au-delà de la durée de l'annonce.
- **Modération** : les annonces arrivent « en attente » et sont validées par paiement, plus un contrôle manuel ou un signalement.
- **Données** : citer OpenStreetMap (ODbL) et la base nationale des lieux de stationnement (Licence Ouverte), ce qui est déjà fait dans l'app.

## 9. Indicateurs à suivre

| Indicateur | Objectif à 3 mois |
|---|---|
| Recherches par semaine | 2 000 |
| Conducteurs qui cliquent sur « Y aller » | > 40 % des recherches |
| Prix signalés par la communauté | 300 |
| Annonces payantes actives | 100 |
| Part des annonces boostées | 15 % |
| Coût d'acquisition d'un propriétaire | < 3 € |

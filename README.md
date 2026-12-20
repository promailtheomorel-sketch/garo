# Placio

**Le bon parking, au bon prix, avant même d'arriver.** Placio trouve tous les parkings autour de ta destination, en voiture ou à moto, partout en Europe. Il affiche le prix pour ta durée, les places et la distance à pied, puis ouvre l'itinéraire dans Google Maps ou Waze.

- App : `index.html` (PWA, aucune installation)
- Page de présentation : `decouvrir.html`
- Dossier marketing, prix et plan de lancement : [MARKETING.md](MARKETING.md)

## Données

- Parkings : OpenStreetMap (Overpass, avec le secours de Nominatim)
- Tarifs officiels en France : base nationale des lieux de stationnement et Saemes, téléchargées chaque semaine par le robot `.github/workflows/data.yml` dans `data/fr.json`
- Prix communautaires et annonces : Supabase (facultatif)
- Places libres en temps réel : flux open data des métropoles (Nantes, Lille, Bordeaux, Rennes, Strasbourg), relus toutes les 30 s dans « Parkings autour de moi »
- Bornes de recharge **situées dans un parking uniquement** : OpenStreetMap partout en Europe, et en France la base nationale IRVE (tarif, puissance, prises, état des points de charge), construite chaque semaine par `tools/build_irve.py` dans `data/irve/`
- Carte : MapLibre et OpenFreeMap. Recherche : Photon et Nominatim. Itinéraire : OSRM.

## Assistant de stationnement (v5)

- **Disponibilité, sans rien inventer** : chaque parking porte une source.
  - *En direct* (pastille pleine) : flux temps réel de la ville.
  - *Communauté* : signalement récent validé par les votes.
  - *Estimé* (pointillés) : prédiction selon l'heure, le jour, le type de parking et l'historique observé.
  - *Inconnu* : aucune donnée.
  
  Une place n'est jamais présentée comme libre sans vérification. La fraîcheur et la fiabilité sont affichées sur la carte et sur chaque fiche.
- **Carte** : couleurs vert, orange et rouge, regroupement natif des parkings (couches MapLibre) et rayon de 100 m à 5 km. Raccourcis : plus proche, moins cher, gratuit, plus dispo.
- **Fiches** :
  - temps en voiture et à pied, tarifs à l'heure et à la journée, horaires ;
  - hauteur, largeur et longueur max, PMR, bornes, vidéosurveillance, couvert, gardiennage ;
  - photo (OSM ou Wikimedia Commons), avis et entrée exacte (`amenity=parking_entrance`).
  
  Une information absente s'affiche « Inconnu ».
- **Stationnement en rue** : règles OSM `parking:*` (gratuit, payant, zone bleue, résidents, livraison, PMR, interdit, durée max, horaires). La disponibilité en rue reste toujours « inconnue ».
- **Filtres combinables** (type, prix max, sécurité, ouvert maintenant, dispo, gabarit du véhicule) avec réinitialisation.
- **« Trouver le meilleur parking »** : score sur 5 critères (prix, disponibilité, proximité, sécurité, accès), pondérable, avec un comparateur « payant proche » contre « gratuit plus loin ».
- **Prédictions** : taux d'occupation et temps pour se garer, toujours libellés « estimation ».
- **Communauté** : signalements avec durée de vie, validation par votes, réputation et avis.
- **Alertes** : fin de stationnement, favori disponible, zone saturée, place signalée libre (notifications du navigateur).
- **Retour au véhicule** : niveau, zone, note et photo, enregistrés automatiquement ou à la main.
- **Modes** : grand véhicule, moto, longue durée, événement.
- **Espace perso** : plusieurs véhicules (dimensions, motorisation), parkings favoris, destinations fréquentes, historique, export et effacement des données (RGPD).
- **Premium** : prédictions détaillées, filtres avancés, alertes personnalisées et statistiques. Sans lien de paiement `premium` dans `config.js`, tout reste ouvert (démo).

### Ce qui demande une intégration externe (clés ou serveur)

| Fonction | Ce qu'il faut |
|---|---|
| Signalements, votes, avis, historique partagé | Supabase configuré et `supabase/schema.sql` (tables `signals`, `signal_votes`, `reviews`, `occupancy_samples`) ; sinon tout reste sur le téléphone |
| Notifications app fermée | Serveur Web Push (clés VAPID) + abonnement push ; aujourd'hui alertes tant que l'app est ouverte |
| Premium vérifié côté serveur | Lien Stripe `premium` dans `config.js`, webhook qui écrit `premium_subscriptions`, puis lecture via `premium_until()` (aujourd'hui : déverrouillage local après retour `?premium=1`) |
| Disponibilité d'autres villes / exploitants | API des exploitants (Indigo, Effia, Q-Park, Saemes…) ou portails open data, souvent avec clé ; table `partners` prête |
| Agenda d'événements automatique | API type OpenAgenda (clé) ; aujourd'hui l'événement est saisi par l'utilisateur |
| Itinéraire piéton détaillé dans l'app | Serveur de routage piéton (OSRM foot, GraphHopper, clé) ; aujourd'hui ouverture dans Google Maps |
| Règles de voirie officielles (Paris, Lyon…) | Jeux open data municipaux ; aujourd'hui OpenStreetMap seul |
| Photos des parkings | Uniquement celles d'OSM et de Wikimedia Commons ; un stockage de photos utilisateurs demanderait de la modération |

## Réservation et propriétaires vérifiés

- « Réserver ma place » : le conducteur saisit sa destination, sa date et sa durée ; l'app classe les box et places des annonces (particuliers et pros) du moins cher au plus cher pour cette durée.
- Pour publier, l'annonceur envoie un justificatif (taxe foncière, acte, bail avec accord de sous-location, Kbis…) et sa pièce d'identité. Les fichiers vont dans le bucket privé `proofs`, jamais lisible par le public.
- Après contrôle, l'administrateur accorde le badge « Propriétaire vérifié » dans Supabase > SQL Editor : `select public.verify_listing('<id>', true);` (ou `false` pour refuser).
- La demande de réservation est enregistrée (table `bookings`) et le conducteur l'envoie au propriétaire par SMS ou e-mail en un geste.

## Activer les annonces payantes

Sans configuration, l'app tourne en **mode démo** : les annonces et les prix signalés restent sur le téléphone.

1. **Supabase** : crée un projet, ouvre *SQL Editor* et exécute `supabase/schema.sql`. Copie ensuite l'URL du projet et la clé `anon` (publique, protégée par les règles RLS) dans `config.js`.
2. **Stripe** : crée un *Payment Link* par offre (`part_0`, `part_1`, `part_5`, `part_30`, `pro_0`, …, `boost_30`) et colle les liens dans `config.js`. Mets comme page de confirmation l'adresse de l'app suivie de `?paid=1`.
3. **Webhook** : déploie `supabase/functions/stripe-webhook`, avec les secrets `STRIPE_SECRET_KEY`, `STRIPE_WEBHOOK_SECRET` et `PLACIO_LINKS`, et abonne-le à l'événement `checkout.session.completed`. L'annonce passe en ligne dès le paiement.

# Placio

**Le bon parking, au bon prix, avant même d'arriver.** Placio trouve tous les parkings autour de ta destination, en voiture ou à moto, partout en Europe. Il affiche le prix pour ta durée, les places et la distance à pied, puis ouvre l'itinéraire dans Google Maps ou Waze.

- App : `index.html` (PWA, aucune installation)
- Page de présentation : `decouvrir.html`
- Dossier marketing, prix et plan de lancement : [MARKETING.md](MARKETING.md)

## Données

- Parkings : OpenStreetMap (Overpass, avec le secours de Nominatim)
- Tarifs officiels en France : base nationale des lieux de stationnement et Saemes, téléchargées chaque semaine par le robot `.github/workflows/data.yml` dans `data/fr.json`
- Prix communautaires et annonces : Supabase (facultatif)
- Carte : MapLibre et OpenFreeMap. Recherche : Photon et Nominatim. Itinéraire : OSRM.

## Activer les annonces payantes

Sans configuration, l'app tourne en **mode démo** : les annonces et les prix signalés restent sur le téléphone.

1. **Supabase** : crée un projet, ouvre *SQL Editor* et exécute `supabase/schema.sql`. Copie ensuite l'URL du projet et la clé `anon` (publique, protégée par les règles RLS) dans `config.js`.
2. **Stripe** : crée un *Payment Link* par offre (`part_0`, `part_1`, `part_5`, `part_30`, `pro_0`, …, `boost_30`) et colle les liens dans `config.js`. Mets comme page de confirmation l'adresse de l'app suivie de `?paid=1`.
3. **Webhook** : déploie `supabase/functions/stripe-webhook`, avec les secrets `STRIPE_SECRET_KEY`, `STRIPE_WEBHOOK_SECRET` et `PLACIO_LINKS`, et abonne-le à l'événement `checkout.session.completed`. L'annonce passe en ligne dès le paiement.

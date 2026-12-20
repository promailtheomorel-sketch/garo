/* Configuration Placio : à remplir pour activer le partage et les paiements.
   - supabaseUrl / supabaseKey : projet Supabase (clé "anon public", faite pour être publique)
   - pay : liens de paiement Stripe (Payment Links), un par formule
     part_0 = publication particulier seule, part_1 = + mise en avant 24 h, part_5, part_30
     pro_0 … pro_30 = idem pour les professionnels
     boost_1, boost_5, boost_30 = mise en avant seule d'une annonce existante
     premium = abonnement Premium (page de confirmation : adresse de l'app + ?premium=1).
       Vide : les fonctions Premium restent ouvertes (démo).
   Laissés vides, l'app fonctionne en mode démo (données gardées sur le téléphone). */
window.PLACIO_CFG = {
  supabaseUrl: "",
  supabaseKey: "",
  pay: {
    part_0: "", part_1: "", part_5: "", part_30: "",
    pro_0: "", pro_1: "", pro_5: "", pro_30: "",
    boost_1: "", boost_5: "", boost_30: "",
    premium: ""
  }
};

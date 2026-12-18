/// ═══════════════════════════════════════════════════════════════
/// MODE BACKEND — interrupteur unique à basculer à l'ouverture du
/// billing Firebase (aucune autre modification nécessaire ailleurs).
/// ═══════════════════════════════════════════════════════════════
///
/// false (DEFAUT, ACTUEL) — MODE INTÉRIMAIRE SANS BILLING :
///   Google exige le plan Blaze (carte bancaire) pour déployer les
///   Cloud Functions. Elles ne sont donc PAS en production. Toute la
///   progression (XP, coins, boutique, récompenses quotidiennes,
///   pubs rewarded, classement, migration invité, suppression de
///   compte) est écrite côté CLIENT, avec les bornes de
///   firestore.rules relaxées (voir firestore.rules, sections
///   « MODE INTÉRIMAIRE »).
///
/// true — MODE SERVEUR (anti-triche, audit P0-2/P0-3/P0-7) :
///   procédure de bascule, une fois le billing ouvert :
///   1. ouvrir le billing Blaze sur le projet iq-arena-b7804 ;
///   2. `firebase deploy --only functions` (functions/index.js est
///      déjà écrit et prêt) ;
///   3. remplacer firestore.rules par firestore.rules.strictes puis
///      `firebase deploy --only firestore:rules` ;
///   4. passer cette constante à true et rebâtir l'APK.
///
/// NOTE : l'envoi/vérification des codes email tente TOUJOURS les
/// Cloud Functions (aucun repli local possible) — message propre si
/// indisponible. `getDailyChallenge` a un repli local (seed daté).
const bool kServerProgressEnabled = false;

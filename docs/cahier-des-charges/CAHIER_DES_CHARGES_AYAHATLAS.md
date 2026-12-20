# CAHIER DES CHARGES FONCTIONNEL ET TECHNIQUE — AYAHATLAS (أطلس الآيات)

> **Version :** `1.0 — Spécification complète pré-développement`  
> **Date :** `20 décembre 2026`  
> **Statut :** `En attente de validation finale avant démarrage du développement (Task 6)`  
> **Plateforme cible initiale :** Application mobile native iOS & Android (`mobile-first`)  
> **Langue principale d'interface :** Arabe (`ar`, RTL intégral) — architecture prête pour le français (`fr`) et l'anglais (`en`)

---

## 1. Présentation générale et contexte du projet

### 1.1 Identité et vision
**AyahAtlas (أطلس الآيات)** est une plateforme éducative mobile de mémorisation du Saint Coran (*Hifz*) et d'apprentissage visuel fondée sur des **cartes mentales interactives, vérifiées et sourcées**.

Contrairement aux applications classiques qui se limitent à un affichage linéaire de versets ou à des schémas statiques peu lisibles sur smartphone, AyahAtlas permet à l'apprenant de **comprendre l'architecture thématique d'une sourate** avant d'en mémoriser les versets, puis d'ancrer cette structure grâce à une intégration directe entre :
1. **Organisation visuelle** (*Visual Organization*) : thèmes principaux, sections, sous-sections et relations sémantiques typées.
2. **Mémorisation guidée** (*Guided Memorization*) : écoute audio synchronisée, répétition, compréhension des transitions (*Rabt*).
3. **Rappel actif** (*Active Recall*) : masquage progressif du texte arabe, textes à trous (*cloze*), rappel du verset suivant et des transitions.
4. **Révision à long terme** (*Long-Term Revision*) : planification adaptative par répétition espacée (**algorithme FSRS**) distinguant clairement l'auto-évaluation de la performance objective mesurée.

### 1.2 Stratégie de déploiement multi-plateforme
Le développement suit une séquence progressive et mutualisée :
1. **Application mobile native iOS et Android** (cœur produit *mobile-first*, utilisable hors ligne).
2. **Studio web interne d'administration et de revue éditoriale/scientifique** (Next.js / TypeScript, bureau).
3. **Plateforme web publique responsive** (phase ultérieure après validation du produit mobile).

Toutes les applications partagent les mêmes services backend, modèles de domaine, validateurs déterministes et jetons de design.

---

## 2. Publics cibles et personnalisation pédagogique

AyahAtlas s'adresse à **l'ensemble des apprenants du Coran** : enfants, débutants, adultes, personnes rencontrant des difficultés de mémorisation, apprenants réguliers et étudiants avancés en *Hifz*.

L'interface propose **trois niveaux de complexité adaptative** (`simple`, `standard`, `advanced`) modifiant la densité de la carte, la taille des unités d'apprentissage, la présence d'icônes d'ancrage et la taille des zones tactiles (44 à 52 dp), **sans jamais altérer le texte coranique canonique**, qui demeure rigoureusement identique pour tous les utilisateurs.

---

## 3. Principes non négociables d'intégrité coranique et multi-riwayat

### 3.1 Intégrité et immuabilité du texte sacré
- **Aucune génération par IA :** le texte coranique ne doit jamais être généré, complété, paraphrasé ou corrigé par un modèle de langage (LLM).
- **Données en lecture seule :** le schéma de base de données `canonical` est protégé par des déclencheurs (*triggers*) interdisant toute opération `UPDATE` ou `DELETE` via l'application, le studio d'administration ou les agents IA.
- **Traçabilité et contrôle :** toute importation s'effectue via un script contrôlé conservant la source, l'identifiant d'édition d'origine, la version, la date, la licence, la méthode de vérification et l'empreinte **SHA-256**.

### 3.2 Architecture native multi-riwayat dès le premier jour
AyahAtlas ne repose jamais sur la seule narration de *Hafs*. Chaque tradition de lecture est modélisée de façon indépendante (Qira'ah, Riwayah/Rawy, école de comptage *‘Ad al-Ay*, édition textuelle, police typographique, édition audio et rapports de validation).

**Cas pilote démonstratif :**
- **Sourate An-Nazi'at (79 — Pilote n° 1)** : **46 versets** selon *Hafs 'an Asim* (comptage *Kufi*, 6 236 versets) contre **45 versets** selon *Warsh 'an Nafi'* (comptage *Madani II*, 6 214 versets). Une clé universelle `surah:ayah` est donc proscrite ; des alignements explicites inter-éditions (`1:1`, `1:N`, `N:1`, `M:N`) sont obligatoires.
- **Sourate An-Naba (78 — Référence visuelle n° 2)** : **40 versets** dans *Hafs* comme dans *Warsh*, utilisée pour valider la grammaire visuelle inspirée du modèle fourni par le fondateur (nœuds-pivots rhétoriques partagés tels que `أَلَمْ` et `لِنُخْرِجَ بِهِ`).

**Règle absolue de synchronisation :** aucun repli silencieux (*silent fallback*) n'est toléré. Si l'audio *Warsh* d'un récitateur est absent ou non audité, l'application l'explique explicitement et ne substitue jamais un audio *Hafs*.

### 3.3 Sources de référence et conformité des licences
| Source | Usage prévu | Contraintes majeures |
| --- | --- | --- |
| **KFGQPC** (`qurancomplex.gov.sa`) | Source primaire textes et polices *Hafs* & *Warsh* | Gratuit pour applications respectant l'intégrité ; **aucune altération** des glyphes/textes ni revente autonome (vérifier `FONT-LICENSE.txt`). |
| **Tanzil Project** (`tanzil.net`) | Oracle secondaire de vérification croisée (*Hafs* uniquement) | **CC BY 3.0** : copie verbatim, attribution, avis de droit d'auteur et lien retour obligatoires. |
| **Quran Foundation API v4** | Métadonnées, minutages audio *Hafs* et matrices *Qira'at* (côté serveur uniquement) | Interdiction stricte de redistribuer les dumps bruts dans un dépôt public et **interdiction stricte d'entraînement/évaluation IA**. |
| **EveryAyah / MP3Quran** | Candidats audio *Hafs* & *Warsh* | Audit obligatoire du découpage des versets (45 vs 46 pour Sourate 79) et des droits commerciaux/hors-ligne avant monétisation. |
| **Références Tafsir** | *Al-Mukhtasar fi al-Tafsir*, *Al-Tahrir wa al-Tanwir*, *Al-Sa'di*, *Ibn Kathir* | Citations structurées et résumés originaux uniquement ; respect des droits d'auteur des éditions modernes. |

---

## 4. Spécification du moteur de cartes mentales

### 4.1 Hiérarchie structurelle et projections non destructives
La hiérarchie s'articule ainsi : `Édition coranique → Sourate → Version de carte → Thème principal → Section thématique → Sous-section → Références de versets / Projections visuelles`.

Pour reproduire proprement les nœuds rhétoriques partagés observés sur l'image de référence (*ex. `لِنُخْرِجَ بِهِ` se ramifiant vers 2–3 cartes*), le système emploie des **projections de clauses non destructives** référençant des décalages Unicode (`start_codepoint`, `end_codepoint`) sur le verset canonique immuable. Un validateur déterministe vérifie la reconstitution exacte caractère par caractère.

### 4.2 Neuf relations sémantiques typées
Toute connexion visuelle possède obligatoirement un type défini, un libellé arabe, une justification (source ou mention d'hypothèse éditoriale) et un codage graphique double (couleur + style de trait/icône) :
1. **Séquentielle (`sequential`)** — تتابعي
2. **Thématique (`thematic`)** — موضوعي
3. **Parallèle (`parallel`)** — متوازٍ
4. **Contraste / Opposition (`contrast`)** — تقابل
5. **Cause et conséquence (`cause_consequence`)** — سبب ونتيجة
6. **Chronologique (`chronological`)** — زمني
7. **Question et réponse (`question_answer`)** — سؤال وجواب
8. **Introduction et conclusion (`intro_conclusion`)** — مقدمة وخاتمة
9. **Support / Preuve (`supporting`)** — داعم

### 4.3 Modes de visualisation et familles de mise en page
- **Vue Vue d'ensemble (*Overview*)** : structure macro de la sourate, thèmes, sections, relations clés, surlignage de chemin.
- **Vue Étude (*Study*)** : une seule section lisible à la fois (`22–26 sp`), audio intégré, pont de transition (*Rabt*), masquage progressif.
- **Vue Linéaire (*Linear*)** : lecture continue de style *Mushaf* avec repères thématiques synchronisés.
- **Mises en page précalculées (`elkjs` dans le Studio)** : flux vertical RTL, séquence horizontale, comparaison bilatérale (*Deux destinées*), arbre hiérarchique, hub radial (optionnel), groupes thématiques imbriqués, éventail de tronc commun (*shared stem fan*).

---

## 5. Pipeline de production IA et gouvernance scientifique

Aucune carte générée par IA n'est publiée automatiquement. Chaque création ou modification suit **8 étapes traçables** :

1. **Préparation des sources** : textes KFGQPC immuables, métadonnées, références de *tafsir* approuvées (exclusion stricte des données restreintes Quran Foundation).
2. **Proposition IA (Modèle A)** : thèmes, découpages, relations typées, étiquettes arabes et citations (ou drapeau `is_editorial_hypothesis`).
3. **Validation déterministe par code (14 contrôles `V-01` à `V-14`)** : hachages, couverture contiguë dans toutes les éditions liées, unicité d'appartenance primaire, réassemblage exact des projections de clauses, absence de nœuds orphelins ou de liens cassés, validité audio et schéma Zod.
4. **Revue IA indépendante (Famille de modèle B distincte)** : critique théologique, logique, pédagogique et linguistique avec sévérité et suggestions.
5. **Seconde revue adversariale** : comparaison brouillon initial / critique / version corrigée / résultats des validateurs pour détecter les régressions et complaisances.
6. **Revue du fondateur (Studio Next.js)** : inspection sur simulateur mobile, diff de versions, sources et alertes. Permet le statut temporaire **`beta_published`** (bêta fermée, badge explicite *« النسخة التجريبية قيد المراجعة العلمية »*).
7. **Portail scientifique qualifié (`awaiting_qualified_review`)** : **contrainte bloquante en base de données** exigeant l'approbation signée d'un spécialiste qualifié en sciences du Coran/*tafsir* avant toute promotion au statut public **`published`**.
8. **Régression finale et publication immuable** : précalcul des mises en page pour 3 gabarits d'écran, génération du pack signé et archivage immuable.

---

## 6. Périmètre fonctionnel (MVP Bêta Fermée vs Évolutions)

### 6.1 Inclus dans le MVP (Phase 1 — Bêta fermée gratuite et sans publicité)
- Accueil et *onboarding* court en 4 étapes (accès invité hors ligne immédiat, sans création de compte imposée).
- Interface arabe RTL complète (`ar`), prête pour `fr`/`en`, zéro chaîne codée en dur.
- Sélecteur de *riwaya* sécurisé (*Hafs Kufi* & *Warsh Madani II*) et niveau de complexité (`simple` / `standard` / `advanced`).
- Sourates pilotes : **An-Nazi'at (79)** et **An-Naba (78)**.
- Bibliothèque, recherche arabe hors ligne, fiche sourate avec badge de statut de revue et gestion des licences.
- Moteur de cartes mentales complet (*Overview*, *Study*, *Linear*, surlignage de chemin, projections de clauses non destructives).
- **4 modes d'apprentissage** : *Apprendre*, *Écouter et répéter*, *Rappel actif* (masquage progressif, *cloze*, verset suivant / *Rabt*) et *Révision FSRS*.
- Lecteur audio robuste (lecture par verset/section, boucle A–B, compteur de répétitions, vitesse, arrière-plan, écran verrouillé, téléchargement hors ligne).
- Suivi de maîtrise à 6 états (auto-évaluation séparée des résultats objectifs).
- Synchronisation hors ligne (*Outbox*) via compte adulte optionnel, export JSON et suppression de compte intégrée.
- Studio web interne v1 (Next.js) avec pipeline IA complet, validateurs déterministes et prévisualisation mobile.

### 6.2 Reporté en Phases 2 et 3
- Extension à *Juz Amma* (37 sourates), puis aux 114 sourates complètes.
- Éditions supplémentaires (*Qaloon*, *Shu'bah*) après validation complète.
- Mode *Quiz* avancé, exercices chronométrés optionnels et liens *Mutashabihat*.
- Localisation complète de l'interface en français et anglais.
- Comptes enfants synchronisés gérés par les parents (avec consentement parental vérifiable COPPA/GDPR-K).
- Application web publique responsive et outils compagnons enseignants/*halaqat*.

---

## 7. Expérience utilisateur et design system

- **Direction artistique (*Sakinah*)** : calme, noble et lisible. Mode clair *parchemin ivoire* (`#F9F6F0`), mode sombre *encre nocturne* (`#0F1419`), émeraude atlas (`#1B5E4B`) et laiton doré (`#B88A3B`).
- **Palette sémantique structurante** : 7 axes thématiques accessibles (contraste WCAG AA `≥ 4,5:1` texte courant / `≥ 3:1` grands titres), toujours doublés d'icônes et de styles de trait pour les utilisateurs daltoniens.
- **Typographie** : polices officielles **KFGQPC Uthmanic Hafs** et **KFGQPC Uthmanic Warsh** (interligne généreux `1,95× – 2,2×` pour éviter toute coupure de *tashkeel*), associées à **IBM Plex Sans Arabic**.
- **Navigation principale RTL (5 onglets de droite à gauche)** : `الرئيسية` (Accueil) | `السور` (Sourates) | `حفظي` (Ma mémorisation) | `المراجعة` (Révision) | `المزيد` (Paramètres & licences), surmontés d'un mini-lecteur audio flottant uniquement lorsqu'une lecture est active.

---

## 8. Architecture technique et modèle de données

- **Mobile (`apps/mobile`)** : React Native + **Expo (SDK 54/55, TypeScript, New Architecture)**.
- **Rendu des cartes mentales (`ADR-002`)** : approche hybride **`@shopify/react-native-skia` + Reanimated** (arêtes, formes, pan/zoom fluide 55–60 FPS) couplée à des calques **`<Text>` natifs** utilisant le moteur HarfBuzz/CoreText de l'OS pour un rendu irréprochable des diacritiques arabes.
- **Moteur de layout (`ADR-003`)** : **`elkjs`** exécuté exclusivement dans le Studio pour précalculer 3 gabarits (`compact_phone`, `large_phone`, `tablet_desktop`).
- **Audio (`ADR-004`)** : **`expo-audio` (licence MIT)** ; *react-native-track-player v5* conservé uniquement en repli si le Spike 0 révèle des limites bloquantes (licence commerciale requise).
- **Backend & persistance (`ADR-005`/`006`)** : **Supabase (PostgreSQL + Auth + RLS + Edge Functions)** découpé en **4 domaines isolés** : `canonical`, `content_maps`, `governance_ai`, `learner_progress`. Stockage local **`expo-sqlite`** avec file transactionnelle *Outbox* (clés d'idempotence UUID).
- **Studio interne (`apps/admin`)** : Next.js (App Router) + TypeScript partageant `shared-types`, `domain`, `content-engine`, `validation` et `design-system`.

---

## 9. Sécurité, confidentialité et protection des mineurs

- **Zéro publicité et zéro SDK de pistage comportemental.**
- **Mode invité hors ligne** ne collectant aucune donnée personnelle (PII).
- **Conformité COPPA / GDPR-K / Google Play Families / Apple Kids** : écran d'âge neutre et **barrière parentale (*Parental Gate*)** avant liens externes, formulaires ou comptes cloud pour mineurs.
- **Protection des secrets et accès** : clés OAuth/IA strictement côté serveur, RLS active sur chaque table utilisateur, MFA obligatoire sur le Studio, validation Zod de toutes les entrées.
- **Droits utilisateurs** : export JSON intégral, suppression définitive de compte intégrée à l'application, et **aucune activation du microphone** sans action explicite et consentement éclairé.

---

## 10. Exigences non-fonctionnelles et plan de qualité

| Critère | Objectif cible |
| --- | --- |
| **Performance carte** | Pan/zoom ≥ 55–60 FPS sur Android milieu de gamme (API 28, 3 Go RAM) et iOS 15.1+ |
| **Démarrage / Hors ligne** | Démarrage à froid < 2,5 s ; ouverture Overview hors ligne < 300 ms ; fonctionnement complet en mode avion |
| **Poids pack hors ligne** | ≤ 1 Mo (texte + carte) ; ≤ 15 Mo par sourate pilote avec audio standard 64 kbps |
| **Intégrité et tests** | 100 % de réussite sur `CT-01`–`CT-08`, les 14 validateurs (`V-01`–`V-14`), tests RLS/immuabilité, E2E (*Maestro* / *Playwright*) et matrice d'appareils 360 dp à tablette |

---

## 11. Feuille de route MVP et risques majeurs

### Jalons prévisionnels (~14 à 17 semaines après autorisation de coder)
- **M0 (Spike 0 — 1 sem.)** : banc d'essai réel typographie KFGQPC/Skia, audio `expo-audio`, archivage des licences et audit des découpages audio de Sourate 79 (`45`/`46`) et 78 (`40`).
- **M1 (1–1,5 sem.)** : monorepo, schéma PostgreSQL 4 domaines, triggers, RLS et import vérifié *Hafs*/*Warsh*.
- **M2 (2–3 sem.)** : 14 validateurs, moteur `elkjs`, pipeline IA multi-modèles, Studio Next.js v1, production bêta des sourates 79 et 78.
- **M3 (2 sem.)** : socle mobile Expo RTL, design system, *onboarding*, bibliothèque, recherche, sélecteur de *riwaya* et licences.
- **M4 (2,5–3 sem.)** : moteur de cartes mentales (*Overview*, *Study* avec `shared_stem_fan`, *Linear*, feuille de verset).
- **M5 (2 sem.)** : lecteur audio synchronisé, mémorisation guidée et rappel actif complet.
- **M6 (2 sem.)** : moteur FSRS, tableaux de révision/progrès, packs hors ligne SHA-256, authentification adulte et sync *Outbox*.
- **M7 (1,5–2 sem.)** : QA complète, accessibilité VoiceOver/TalkBack, audit sécurité/vie privée et lancement bêta fermée (TestFlight & Google Play Internal).

### Risques majeurs suivis (`RISKS.md`)
- Divergence de numérotation inter-riwayat (`R-01`) et découpage audio *Warsh* (`R-02`).
- Restrictions de licences tierces et clauses anti-IA de Quran Foundation (`R-03`).
- Hallucinations IA et absence de validation scientifique (`R-04`, `R-12`).
- Coupure de diacritiques arabes ou lenteur de rendu mobile (`R-05`, `R-06`).
- Corruption involontaire de versets via le découpage visuel (`R-11` — résolu par `PD-14`).

---

## 12. Référentiel documentaire associé

L'ensemble des spécifications techniques détaillées associées au présent cahier des charges se trouve dans :
- [PROJECT_DECISIONS.md](../../PROJECT_DECISIONS.md) • [OPEN_QUESTIONS.md](../../OPEN_QUESTIONS.md) • [RISKS.md](../../RISKS.md) • [AGENT_RULES.md](../../AGENT_RULES.md)
- `docs/discovery/`, `docs/product/`, `docs/research/`, `docs/requirements/`, `docs/content-governance/`, `docs/ux-ui/`, `docs/architecture/`, `docs/database/`, `docs/api/`, `docs/quality/`
- Guide d'implémentation pour agent de code : [coding-agent-implementation-guide.md](../architecture/coding-agent-implementation-guide.md)

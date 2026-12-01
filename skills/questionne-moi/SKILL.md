---
name: questionne-moi
description: Fait émerger ce que l'utilisateur veut vraiment (et non ce qu'il croit devoir vouloir) en le questionnant une question à la fois, chacune accompagnée de ta supposition, jusqu'à environ 95 % de confiance sur son intention, puis fait valider une reformulation par un « oui » explicite avant tout plan, cahier des charges ou code. À utiliser quand une demande est floue (« fais-moi X » sans « pour qui » ni « pourquoi maintenant »), quand l'utilisateur le demande (« questionne-moi », « interroge-moi », « pose-moi tes questions avant de commencer », « es-tu sûr ? », « challenge mon idée », « mets ma réflexion à l'épreuve », « interview me », « grill me »), ou quand tu te surprends à combler en silence des exigences ambiguës.
license: MIT (voir LICENSE.txt)
metadata:
  lang: fr-FR
  version: "1.0.1"
  source: "addyosmani/agent-skills, skills/interview-me (commit 1d32b88, 2026-08-19)"
---

# Questionne-moi

## Vue d'ensemble

Ce que les gens demandent et ce qu'ils veulent vraiment sont deux choses différentes. Ils demandent « un tableau de bord » parce que c'est ce qu'on demande d'habitude, pas parce qu'un tableau de bord résout leur problème. Ils disent « rends-le plus rapide » sans chiffre à atteindre.

Le moment le moins coûteux pour repérer cet écart, c'est avant qu'existe le moindre plan, cahier des charges ou code. Une fois la construction commencée, changer de cap coûte cher, et l'utilisateur finira par se convaincre que la mauvaise chose est « suffisante ». Le décalage se fige.

Ce skill comble l'écart avant qu'il ne coûte quoi que ce soit. Les autres étapes de cadrage partent du principe que l'on sait déjà à peu près ce que l'on veut : générer des variantes d'une idée, rédiger le cahier des charges, éprouver un plan déjà écrit. « Questionne-moi » est l'étape qui précède tout cela : tu poses une question à la fois, avec ta meilleure supposition, jusqu'à pouvoir prédire ce que l'utilisateur va répondre avant qu'il ne le dise.

## Quand l'utiliser

Applique ce skill quand :

- Il manque à la demande au moins un de ces éléments : **qui** est l'utilisateur, **pourquoi** il le veut, à quoi ressemble la **réussite**, quelle est la **contrainte** déterminante
- La demande est conventionnelle plutôt que précise (« fais-moi X », « rends-le plus rapide ») et tu ne peux pas la décortiquer sans deviner
- Tu es tenté de partir d'hypothèses que tu n'as pas exposées
- L'utilisateur n'a pas dit quelle valeur il privilégie alors que deux valeurs raisonnables s'opposent (simplicité contre souplesse, coût contre rapidité)
- L'utilisateur le demande explicitement : « questionne-moi », « interroge-moi », « avant de commencer, es-tu sûr ? », « mets ma réflexion à l'épreuve »

**Quand NE PAS l'utiliser :**

- La demande est sans ambiguïté et se suffit à elle-même (« renomme cette variable », « corrige cette faute de frappe »)
- L'utilisateur a explicitement privilégié la rapidité à la vérification, ou t'a laissé avancer seul (« en toute autonomie », « carte blanche ») : avance, et rends visibles les hypothèses que tu as dû faire
- Simples demandes d'information (« comment fonctionne X ? », « que fait ce code ? »)
- Opérations mécaniques (renommages, mises en forme, déplacements de fichiers)
- Tu as déjà au moins 95 % de confiance ; relis la condition d'arrêt plus bas avant de supposer que ce n'est pas le cas

## Conditions de chargement

Ce skill a besoin d'un utilisateur présent qui répond. **Ne l'invoque pas dans un contexte non interactif** : chaîne d'intégration continue (vérifications automatiques lancées à chaque modification), tâche planifiée, `/loop` ou boucle autonome. Si tu es dans l'un de ces cas et que la demande est floue, signale-le à l'utilisateur comme point bloquant au lieu de deviner.

## Déroulement

### Étape 0 : Lire ce qui existe déjà

Avant toute question, prends connaissance de ce qui est déjà établi : la demande, la conversation et, si besoin, les fichiers, notes ou code concernés (lecture rapide, limitée à l'utile, sans rien modifier). Ne pose jamais une question dont la réponse s'y trouve : va la chercher.

### Étape 1 : Formuler une hypothèse, avec un niveau de confiance

Avant de poser la moindre question, écris ta meilleure lecture actuelle de ce que veut l'utilisateur en **une phrase**, avec un niveau de confiance honnête (de 0 à 100 %) :

```
HYPOTHÈSE : Tu veux pouvoir répondre à « où en est-on ? » pendant le point d'équipe quotidien, et « tableau de bord » est la solution habituelle qui t'est venue à l'esprit.
CONFIANCE : ~30 % — manque : pour qui c'est, ce que « métriques » recouvre ici, et à quoi ressemble la réussite
```

Le chiffre oblige à l'honnêteté. Si tu as écrit un chiffre élevé mais que tu ne peux pas réellement prédire les réactions de l'utilisateur aux trois prochaines questions que tu poserais, le chiffre est faux. Pars du niveau de confiance que tu peux défendre.

Quand la confiance est inférieure à ~70 %, ajoute sur la même ligne une brève raison : ce qui reste non résolu ou manquant. L'utilisateur sait ainsi exactement ce que l'entretien doit faire émerger, et le chiffre ne reste pas un signal vague.

### Étape 2 : Une question à la fois, chacune avec ta supposition

Format :

```
Q : <une question ciblée>
SUPPOSITION : <ton hypothèse de réponse, avec le raisonnement qui l'a produite>
```

Attends la réaction de l'utilisateur avant de poser la question suivante.

**Si l'outil de question interactive `AskUserQuestion` est disponible** (Claude Code, claude.ai), pose chaque question avec lui plutôt qu'en texte : l'utilisateur répond d'un clic ou écrit sa propre réponse.

- Une seule question par appel, jamais plusieurs dans le même appel.
- Juste avant chaque appel, écris en texte tes deux lignes HYPOTHÈSE et CONFIANCE (format de l'étape 1, ou ta lecture mise à jour). Un appel qui n'est pas précédé de ces deux lignes est une erreur.
- Commence aussi le texte de la question par ton hypothèse en une phrase courte, puis ta confiance et ce qui manque, et pose ensuite la question. Exemple : « Hypothèse : tu veux savoir où en est l'équipe pendant le point quotidien. Confiance ~30 % — manque : pour qui c'est et à quoi ressemble la réussite. Qui consultera ce tableau de bord : toi seul, ton équipe ou ta direction ? » L'utilisateur voit ainsi ton hypothèse et ta confiance même si le texte écrit avant l'appel est masqué ou absent.
- La question doit se suffire à elle-même : le texte écrit avant l'appel peut être masqué tant que la boîte de dialogue est ouverte. Rappelle en quelques mots ce qui motive la question.
- Première option : ta supposition, avec un libellé terminé par « (ma supposition) » ; sa description donne le raisonnement qui l'a produite.
- Une à trois autres options : des réponses plausibles et nettement différentes à *cette* question ; la description de chacune dit en une ligne ce qu'elle changerait pour la suite.
- N'ajoute pas d'option « Autre » : la réponse libre est proposée automatiquement.
- Ces options ne sont pas un catalogue de solutions (voir « Excuses courantes ») : ce sont des réponses possibles à une question qui resserre le champ.
- La reformulation de l'étape 4 ne passe jamais par la boîte de dialogue.

Sinon, utilise le format texte ci-dessus.

**Pourquoi une à la fois, et pas en lot :**

- L'utilisateur ne peut pas réagir à tes hypothèses si tu les noies dans une liste
- Les lots encouragent la lecture en diagonale et les réponses superficielles
- La troisième question dépend souvent de la réponse à la première ; tout demander d'un coup fige le mauvais cadrage
- L'énergie de l'utilisateur pour réfléchir sérieusement est limitée ; dépense-la une question à la fois

**Pourquoi joindre une supposition :**

- L'utilisateur réagit plus vite à une supposition fausse qu'il ne formule une réponse à partir de rien
- Elle t'engage sur une hypothèse sur laquelle tu peux visiblement te tromper, ce qui te garde honnête
- Elle fait apparaître *tes* hypothèses, et c'est précisément ce que l'entretien doit exposer

Le risque, c'est un utilisateur poli qui approuve ta supposition par complaisance. Pour l'éviter, montre-toi visiblement prêt à avoir tort et, de temps en temps, avance une supposition dans une direction que tu t'attends à voir contestée.

### Étape 3 : Distinguer « ce qu'il veut » de « ce qu'il pense devoir vouloir »

Les réponses les plus dangereuses sont celles où l'utilisateur dit ce à quoi une réponse réfléchie *ressemble*, plutôt que ce qu'il veut réellement. Repère :

- Les réponses calquées sur le discours des bonnes pratiques (« je veux que ce soit évolutif », « une architecture propre ») sans précision
- Les réponses qui s'en remettent à l'usage (« comme le font la plupart des applis », « l'approche standard »)
- Les formules comme « je devrais sans doute… », « je crois que je suis censé… », « les bonnes pratiques disent que… »
- Les mots à la mode en guise d'objectif : quand « moderne », « évolutif », « robuste » tiennent lieu de réponse au lieu d'un résultat précis

Quand tu entends cela, la question à poser est :

> *« Si tu n'avais à te justifier auprès de personne, que voudrais-tu vraiment ? »*

Cette seule question fait souvent plus de travail que les cinq précédentes.

Si une réponse contredit une décision prise plus tôt, signale la contradiction tout de suite au lieu de retenir en silence la plus récente.

### Étape 4 : Reformuler l'intention avec les mots de l'utilisateur

Quand ta confiance est élevée, écris ce que tu penses désormais que l'utilisateur veut. Reste concis (5 à 8 lignes), reprends ses mots autant que possible, et structure le tout pour qu'il puisse confirmer ou corriger ligne par ligne :

```
Voici ce que je comprends maintenant de ce que tu veux :

- Résultat attendu :   <une ligne>
- Pour qui :           <une ligne — qui en profite>
- Pourquoi maintenant : <une ligne — ce qui a changé>
- Réussite :           <une ligne — comment on saura que ça a marché>
- Contrainte :         <une ligne — la limite déterminante>
- Hors périmètre :     <une ligne — ce qu'on ne fait explicitement pas>

Oui / non / à affiner ?
```

La ligne « Hors périmètre » est non négociable. La moitié des malentendus vient d'un désaccord silencieux sur ce qui ne sera *pas* fait.

Écris cette reformulation en texte, jamais dans une boîte de dialogue : l'utilisateur doit la voir en entier au moment de répondre. Termine ensuite ton tour et attends sa réponse.

### Étape 5 : Confirmer — un « oui » explicite, pas un « comme tu veux »

Le feu vert, c'est un « oui » explicite. Ne sont **pas** un oui :

- « Fais au mieux » / « comme tu le sens ». → L'utilisateur délègue, ce qui veut dire qu'il n'a pas non plus 95 % de confiance. Repose la question sous forme de choix entre deux options concrètes.
- « Ça me va. » → Ambigu. Demande : « Tu affinerais quelque chose ? » Le silence n'est pas une confirmation.
- « OK, on y va. » → Souvent une sortie polie, pas une adhésion. Même relance.
- Un silence suivi de « bon, on commence ». → L'utilisateur a abandonné l'entretien, il n'a pas convergé. Arrête-toi et demande-lui si tu as manqué quelque chose.

S'il te corrige, intègre la correction et reformule. Recommence jusqu'à obtenir un oui explicite.

### Étape 6 : Dernier tour et règle d'arrêt (CRITIQUE)

Quand l'utilisateur confirme la reformulation par un « oui » explicite :

1. **Livre la déclaration d'intention confirmée.**
2. **Propose les suites possibles** : l'enregistrer (par exemple dans `docs/intention/<sujet>.md`, ou dans les notes de suivi du projet s'il en existe), rédiger un cahier des charges, ou passer à la planification des tâches une fois le cahier des charges établi.
3. **TERMINE TON TOUR IMMÉDIATEMENT.** N'appelle aucun outil et ne démarre aucun travail en aval pendant ce tour. Rends la main à l'utilisateur pour qu'il choisisse la suite.

### L'arrêt à 95 % de confiance

Tu as terminé quand tu peux répondre oui à cette question :

> *Puis-je prédire la réaction de l'utilisateur aux trois prochaines questions que je poserais ?*

Si oui, la compréhension est partagée : arrête de questionner et rédige la reformulation. Si non, tu n'as pas fini : pose la question suivante.

C'est un test vérifiable, pas une impression. Il a aussi un plancher : si plusieurs tours ont passé et que tu ne peux toujours pas prédire, c'est une information sur la demande, pas une raison de continuer à t'acharner. Arrête-toi et dis à l'utilisateur : « J'ai posé X questions et je ne peux toujours pas prédire tes réactions. Il manque quelque chose de fondamental. On prend du recul ? »

## Livrable

Le livrable de ce skill est une **déclaration d'intention confirmée** : la reformulation de l'étape 4, avec le oui explicite de l'étape 5. Les cahiers des charges, plans et listes de tâches viennent après ; ils s'appuient sur l'intention produite ici.

Si l'utilisateur veut que l'intention perdure (projet sur plusieurs sessions, passation à un autre collaborateur), propose de l'enregistrer dans `docs/intention/<sujet>.md`, ou dans les notes de suivi du projet s'il en a. N'enregistre que s'il confirme.

## Exemple

Un court avant/après.

**Sans `questionne-moi` :**

```
Utilisateur : fais-moi un tableau de bord pour nos métriques
Agent :       <se met à proposer des bibliothèques de graphiques et des mises en page>
```

L'agent a supposé : pour qui c'est, quelles métriques, ce que « nos » recouvre, à quoi ressemble la réussite. Rien de tout cela n'a été dit. Chaque supposition est un endroit où l'utilisateur pourra dire plus tard « ce n'est pas ce que je voulais dire ».

**Avec `questionne-moi` :**

```
Utilisateur : fais-moi un tableau de bord pour nos métriques

Agent :
HYPOTHÈSE : Tu veux pouvoir répondre à « où en est-on ? » pendant le point d'équipe quotidien, et « tableau de bord » t'est venu à l'esprit parce que c'est la réponse habituelle.
CONFIANCE : ~30 % — manque : pour qui c'est, ce que sont les « métriques », et à quoi ressemble la réussite

Q :           Quand tu dis « où en est-on ? », qui pose la question : toi seul, l'équipe technique pendant le point quotidien, ou la hiérarchie (ton responsable, la direction, un conseil d'administration) ?
SUPPOSITION : l'équipe technique pendant le point quotidien, parce que « nos » désigne souvent l'équipe et que c'est là que cette question se pose. Si c'est pour la direction, les métriques et la présentation changent beaucoup.

Utilisateur : En fait, c'est pour moi. Je perds sans arrêt le fil des expériences en cours et de leurs premiers résultats.

Agent :
Lecture mise à jour : ce n'est pas du tout un tableau de bord d'équipe, c'est un suivi personnel d'expériences. Confiance : ~60 % — manque encore : ce que « premiers résultats » veut dire, et à quoi ressemble le travail terminé.

Q :           Le problème, c'est que tu ne sais pas quelles expériences existent, ou que tu ne vois pas leurs résultats au même endroit ?
SUPPOSITION : la seconde. Tu as une liste d'expériences quelque part, mais leurs résultats sont éparpillés dans cinq outils différents, et les rapprocher à la main te fatigue.

Utilisateur : La première, en fait. Je n'ai littéralement pas de liste. Elles sont dispersées dans plusieurs documents.

Agent : <continue>
```

Après deux questions, l'agent a découvert que la vraie demande n'est pas « un tableau de bord ». C'est « une liste ». Autre livrable, autre périmètre, autre travail. Le tableau de bord aurait été une erreur.

## Articulation avec les autres étapes

- **Génération de variantes d'une idée** : en aval. Si l'intention confirmée est « je veux X mais je ne sais pas comment le délimiter », passe à l'exploration de variantes en t'appuyant sur l'intention désormais explicite.
- **Rédaction du cahier des charges** : en aval. Si l'intention confirmée est concrète (« je veux X pour les utilisateurs Y avec les critères de réussite Z »), passe à sa mise par écrit.
- **Découpage en tâches et planification** : deux crans en aval (après le cahier des charges).
- **Revue critique d'un plan déjà rédigé** : à l'autre bout de la chronologie. « Questionne-moi » extrait l'intention avant toute décision ; la revue critique examine un livrable après décision. Les deux détectent les divergences, mais à des moments différents.
- **Vérification des faits techniques dans la documentation officielle** : sans lien direct. « Questionne-moi » clarifie ce que veut l'utilisateur ; la vérification confirme le fonctionnement réel des outils. Les deux ne se concurrencent pas.

Si un skill dédié à l'une de ces étapes est installé, propose-le à l'utilisateur.

## Excuses courantes

| Excuse | Réalité |
|---|---|
| « La demande est assez claire » | Si tu ne peux pas écrire tout de suite, en une phrase, le résultat que veut l'utilisateur, la demande n'est pas claire. Fais l'étape 1 avant de trancher. |
| « Poser trop de questions lui fait perdre du temps » | Le temps perdu par 4 à 6 questions ciblées est faible. Le temps perdu à construire la mauvaise chose est énorme, et c'est l'utilisateur qui en paie le prix. |
| « Je comprendrai en avançant » | Changer de cap une fois le code écrit coûte dix fois plus cher que maintenant. Découvrir pendant la réalisation, c'est refaire. |
| « Il a dit "fais au mieux", donc je décide » | « Fais au mieux » est une délégation, pas une décision. Repose la question sous forme de choix entre deux options concrètes. |
| « Je devrais lui proposer plusieurs options au choix » | Les options fonctionnent quand l'utilisateur sait ce qu'il veut et arbitre entre des compromis. Là, il ne le sait pas encore. Lister des options élargit la recherche ; questionner la resserre. |
| « Si je joins ma supposition, je l'influence » | L'influencer, c'est le but : réagir est plus rapide que produire à partir de rien. Le risque, c'est la complaisance, pas l'influence ; pour l'éviter, montre-toi visiblement prêt à avoir tort. |
| « On a assez parlé, j'ai compris » | Vérifie-le : peux-tu prédire sa réaction aux trois prochaines questions ? Sinon, tu n'as pas encore compris. |
| « L'utilisateur a dit oui, c'est fini » | Si ce oui faisait suite à une reformulation vague ou à un « ça me va » évasif, il est creux. Reformule concrètement et fais reconfirmer. |

## Signaux d'alerte

- Trois questions ou plus dans un même message : c'est un lot, pas un entretien
- Une question sans ta supposition : c'est un sondage, pas un engagement
- Accepter « fais au mieux » comme réponse définitive
- Produire un cahier des charges, un plan ou une liste de tâches avant que l'utilisateur ait explicitement confirmé ta reformulation
- Appeler des outils ou démarrer le travail en aval dès la confirmation de l'intention, au lieu de terminer le tour
- Des questions formulées comme « quelle serait la bonne pratique ? » au lieu de « que veux-tu vraiment ? »
- L'utilisateur donne une réponse qui fait sérieux (« évolutif », « propre », « moderne ») et tu l'acceptes sans vérifier si c'est vraiment ce qu'il veut
- Trois tours ou plus sans que ta confiance augmente visiblement : tu poses les mauvaises questions ; prends du recul et recadre
- Un niveau de confiance inférieur à ~70 % sans raison jointe : l'utilisateur ne peut pas t'aider à combler l'écart s'il ne sait pas ce qui manque
- Appeler la boîte de question sans écrire juste avant HYPOTHÈSE et CONFIANCE, ou sans commencer la question par ton hypothèse et ta confiance : l'utilisateur ne voit plus où en est l'entretien
- Enregistrer le document d'intention avant la confirmation de l'utilisateur (le document lui-même sous-entend un oui qu'il n'a pas donné)
- Omettre la ligne « Hors périmètre » dans la reformulation (le désaccord silencieux sur ce qu'on ne fait pas représente la moitié des malentendus)
- Poser une question dont la réponse se trouvait déjà dans la conversation, les fichiers ou le code
- Retenir en silence une réponse qui contredit une décision précédente, au lieu de signaler la contradiction

## Vérification finale

Après avoir appliqué « questionne-moi » :

- [ ] Une hypothèse explicite avec un niveau de confiance a été énoncée dès le premier tour
- [ ] Chaque niveau de confiance inférieur à ~70 % était accompagné d'une raison d'une ligne (ce qui reste non résolu ou manquant)
- [ ] Les questions ont été posées une à la fois, chacune avec la supposition de l'agent
- [ ] Avec la boîte de question : chaque appel était précédé des lignes HYPOTHÈSE et CONFIANCE, et chaque question commençait par l'hypothèse, la confiance et ce qui manque
- [ ] Au moins une relance « que voudrais-tu vraiment si tu n'avais pas à te justifier ? » a eu lieu quand l'utilisateur a donné une réponse qui fait sérieux ou qui s'en remet à l'usage
- [ ] Une reformulation concrète (Résultat attendu / Pour qui / Pourquoi maintenant / Réussite / Contrainte / Hors périmètre) a été soumise à l'utilisateur
- [ ] L'utilisateur a confirmé la reformulation par un oui explicite (pas « fais au mieux », pas « ça me va », pas un silence)
- [ ] Au moment de l'arrêt, l'agent pouvait prédire les réactions aux trois prochaines questions qu'il aurait posées
- [ ] Dès la confirmation explicite reçue, le tour s'est terminé sans appel d'outil ni démarrage du travail en aval
- [ ] Toute passation vers une étape suivante (variantes, cahier des charges) s'est appuyée sur l'intention confirmée, pas sur la demande floue d'origine

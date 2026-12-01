# Questionne-moi — provenance and differences from the original

> Information file for humans. Claude does not load it (only `SKILL.md` is loaded).

## Provenance

- **Original:** the "interview-me" skill by Addy Osmani, repository <https://github.com/addyosmani/agent-skills>, file `skills/interview-me/SKILL.md`, version of 2026-08-19 (commit `1d32b88`).
- **License:** MIT, kept for the original and for the adaptation (see `LICENSE.txt`).
- **French adaptation:** Kugan, version 1.0.0 of 2026-11-30, version 1.0.1 of 2026-12-01.
- **Additional ideas:** two safeguards inspired by the "interview-me" skill by Neeeophytee, repository <https://github.com/Neeeophytee/finding-unknowns-skills> (MIT license), rephrased in French.

## Differences from the original

1. **Full French translation**, formats included: HYPOTHÈSE (hypothesis), CONFIANCE (confidence), Q, SUPPOSITION (guess); the restatement uses « Résultat attendu / Pour qui / Pourquoi maintenant / Réussite / Contrainte / Hors périmètre » (expected outcome / for whom / why now / success / constraint / out of scope).
2. **Technical name `questionne-moi`** (lowercase, as the Agent Skills open standard requires, to stay compatible with claude.ai and other tools); display title « Questionne-moi » ("Question me"). Command: `/questionne-moi`, or `/questionne-moi:questionne-moi` when installed as a Claude Code plugin.
3. **French triggers** added to the description (« questionne-moi », « interroge-moi », « pose-moi tes questions avant de commencer »…); English triggers kept ("interview me", "grill me").
4. **Step 0 "Read what already exists":** never ask what is already written in the conversation, the files or the code (Neeeophytee's idea).
5. **Contradictions flagged:** an answer that contradicts an earlier decision is flagged instead of being silently kept (Neeeophytee's idea).
6. **`AskUserQuestion` dialog** used when available (Claude Code, claude.ai): one question per call, the guess as the first option « (ma supposition) », other plausible answers next. The HYPOTHÈSE and CONFIANCE lines are required right before each call, and the question text itself starts with a short hypothesis, the confidence level and what is missing, so the user sees them even when the model skips the text before the dialog (seen on claude.ai; added in version 1.0.1). The original text format remains the fallback. The step 4 restatement always stays in text.
7. **"When not to use":** adds the case where the user lets the agent proceed alone (« en toute autonomie », « carte blanche »); the agent then proceeds and makes its assumptions visible.
8. **References to the other skills of the original repository** (`idea-refine`, `spec-driven-development`, `planning-and-task-breakdown`, `doubt-driven-development`, `source-driven-development`) replaced with generic steps, since those skills are not necessarily installed.
9. **Suggested save path:** `docs/intention/<sujet>.md` (instead of `docs/intent/[topic].md`), or the project's tracking notes if any.
10. **Header:** `license` and `metadata` fields added (language `fr-FR`, version, source). No Claude Code-specific field is used, so the skill can be imported elsewhere.
11. **claude.ai archive:** the ZIP attached to the GitHub releases uses a shorter description, because claude.ai accepts at most 200 characters. The body of the skill is identical.

-----------------------

# Questionne-moi — provenance et écarts avec l'original

> Fichier d'information pour les humains. Il n'est pas chargé par Claude (seul `SKILL.md` l'est).

## Provenance

- **Original :** skill « interview-me » d'Addy Osmani, dépôt <https://github.com/addyosmani/agent-skills>, fichier `skills/interview-me/SKILL.md`, version du 2026-08-19 (commit `1d32b88`).
- **Licence :** MIT, conservée pour l'original et pour l'adaptation (voir `LICENSE.txt`).
- **Adaptation française :** Kugan, version 1.0.0 du 2026-11-30, version 1.0.1 du 2026-12-01.
- **Idées complémentaires :** deux garde-fous inspirés du skill « interview-me » de Neeeophytee, dépôt <https://github.com/Neeeophytee/finding-unknowns-skills> (licence MIT), reformulés en français.

## Écarts avec l'original

1. **Traduction intégrale en français**, y compris les formats : HYPOTHÈSE, CONFIANCE, Q, SUPPOSITION ; reformulation « Résultat attendu / Pour qui / Pourquoi maintenant / Réussite / Contrainte / Hors périmètre ».
2. **Nom technique `questionne-moi`** (en minuscules, comme l'exige la norme ouverte des skills pour rester compatible avec claude.ai et les autres outils) ; titre affiché « Questionne-moi ». Commande : `/questionne-moi`, ou `/questionne-moi:questionne-moi` une fois installé en plugin Claude Code.
3. **Déclencheurs français** ajoutés à la description (« questionne-moi », « interroge-moi », « pose-moi tes questions avant de commencer »…) ; déclencheurs anglais conservés (« interview me », « grill me »).
4. **Étape 0 « Lire ce qui existe déjà »** : ne jamais demander ce qui est déjà écrit dans la conversation, les fichiers ou le code (idée Neeeophytee).
5. **Contradictions signalées** : une réponse qui contredit une décision antérieure est signalée au lieu d'être retenue en silence (idée Neeeophytee).
6. **Boîte de dialogue `AskUserQuestion`** utilisée quand elle est disponible (Claude Code, claude.ai) : une question par appel, la supposition en première option « (ma supposition) », d'autres réponses plausibles ensuite. Les lignes HYPOTHÈSE et CONFIANCE sont obligatoires juste avant chaque appel, et le texte de la question commence lui-même par une courte hypothèse, la confiance et ce qui manque : l'utilisateur les voit même quand le modèle saute le texte qui précède la boîte (constaté sur claude.ai ; ajouté en version 1.0.1). Le format texte d'origine reste la solution de repli. La reformulation de l'étape 4 reste toujours en texte.
7. **« Quand ne pas l'utiliser »** : ajout du cas où l'utilisateur laisse l'agent avancer seul (« en toute autonomie », « carte blanche ») ; l'agent avance alors en rendant ses hypothèses visibles.
8. **Renvois aux autres skills du dépôt d'origine** (`idea-refine`, `spec-driven-development`, `planning-and-task-breakdown`, `doubt-driven-development`, `source-driven-development`) remplacés par des étapes génériques, ces skills n'étant pas forcément installés.
9. **Chemin d'enregistrement proposé** : `docs/intention/<sujet>.md` (au lieu de `docs/intent/[topic].md`), ou les notes de suivi du projet s'il en existe.
10. **En-tête** : ajout des champs `license` et `metadata` (langue `fr-FR`, version, source). Aucun champ propre à Claude Code n'est utilisé, pour rester importable ailleurs.
11. **Archive pour claude.ai** : le ZIP joint aux releases GitHub porte une description plus courte, car claude.ai accepte 200 caractères au plus. Le corps du skill est identique.

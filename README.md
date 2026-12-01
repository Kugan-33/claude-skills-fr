# claude-skills-fr

French-language [Agent Skills](https://agentskills.io) for Claude, by Kugan. Each skill works in Claude Code (as a plugin), with any tool that supports the Agent Skills open standard, and on claude.ai.

## Skills

| Skill | What it does |
| --- | --- |
| [questionne-moi](skills/questionne-moi/) | French adaptation of Addy Osmani's [interview-me](https://github.com/addyosmani/agent-skills/tree/main/skills/interview-me). Before any plan, spec or code, Claude asks one question at a time, each with its own guess, until it is about 95% confident about what you really want. It then asks you to confirm a restatement with an explicit "yes". Version 1.0.1. |

## Installation

### Claude Code (plugin)

In a Claude Code session started in a terminal:

```
/plugin marketplace add Kugan-33/claude-skills-fr
/plugin install questionne-moi@skills-kugan
```

From a shell:

```
claude plugin marketplace add Kugan-33/claude-skills-fr
claude plugin install questionne-moi@skills-kugan
```

In the Claude desktop app (Code tab), where `/plugin` does not work:

1. Open **Plugins** in the sidebar, then use the **Add** menu (top right) to add a marketplace: `Kugan-33/claude-skills-fr`.
2. Scroll to the very bottom of the Plugins page. The section that lists the marketplaces added with Claude Code now shows `skills-kugan`: open it.
3. Add **Questionne-moi** to this computer and confirm the warning. The plugin then appears in your plugins, marked as installed locally, and in the **+** menu next to the prompt box, under Plugins.

The search box of the Plugins page did not find it in our tests: use the bottom section.

The skill then starts on its own when a request is vague, or on demand with `/questionne-moi:questionne-moi` (also `/questionne-moi` when no other skill uses that name).

### Other tools (`skills` command)

With Node.js, the [`skills`](https://github.com/vercel-labs/skills) command installs the skill for Claude Code and for other compatible agents:

```
npx skills add Kugan-33/claude-skills-fr --skill questionne-moi
```

Add `-g` to install it for all your projects.

### claude.ai

1. Download `questionne-moi.zip` from the [releases page](https://github.com/Kugan-33/claude-skills-fr/releases).
2. On claude.ai, open the Plugins page (skills are now managed there), add a plugin and upload the ZIP. Code execution must be enabled in the settings.

The ZIP uses a shorter description, because claude.ai accepts at most 200 characters.

### Manual copy

Copy the `skills/questionne-moi/` folder into `~/.claude/skills/` (all your projects) or into the `.claude/skills/` folder of a project. The `outils/Installer-Questionne-moi.ps1` script does it for you and checks the copy.

## Tools (`outils/`)

PowerShell scripts, commented in French:

| Script | Role |
| --- | --- |
| `Installer-Questionne-moi.ps1` | Installs or updates the skill in your personal skills, with a SHA-256 check of each file. `-Desinstaller` removes it, `-DossierCible` picks another skills folder. Windows PowerShell 5.1 or PowerShell 7. |
| `Tester-Questionne-moi.ps1` | Runs 5 automated scenarios through `claude -p` and writes a report. Needs PowerShell 7 and a signed-in Claude Code. Each turn is a model call and uses your Claude quota. |
| `Construire-Archive-ClaudeAi.ps1` | Builds the claude.ai ZIP (short description, limits checked). |

## Credits and license

MIT license (see [`LICENSE`](LICENSE)). `questionne-moi` adapts the "interview-me" skill by Addy Osmani ([addyosmani/agent-skills](https://github.com/addyosmani/agent-skills), MIT) and takes two safeguards from Neeeophytee's version ([finding-unknowns-skills](https://github.com/Neeeophytee/finding-unknowns-skills), MIT). Provenance and differences from the original: [`skills/questionne-moi/NOTICE.md`](skills/questionne-moi/NOTICE.md).

-----------------------

# claude-skills-fr

Des [skills](https://agentskills.io) (compétences) en français pour Claude, par Kugan. Chaque skill fonctionne dans Claude Code (en plugin), dans tout outil compatible avec la norme ouverte des skills, et sur claude.ai.

## Skills

| Skill | Ce qu'il fait |
| --- | --- |
| [questionne-moi](skills/questionne-moi/) | Adaptation française du skill [interview-me](https://github.com/addyosmani/agent-skills/tree/main/skills/interview-me) d'Addy Osmani. Avant tout plan, cahier des charges ou code, Claude pose une question à la fois, chacune avec sa supposition, jusqu'à environ 95 % de confiance sur ce que tu veux vraiment. Il te fait ensuite confirmer une reformulation par un « oui » explicite. Version 1.0.1. |

## Installation

### Claude Code (plugin)

Dans une session Claude Code lancée dans un terminal :

```
/plugin marketplace add Kugan-33/claude-skills-fr
/plugin install questionne-moi@skills-kugan
```

Depuis un shell :

```
claude plugin marketplace add Kugan-33/claude-skills-fr
claude plugin install questionne-moi@skills-kugan
```

Dans l'application de bureau Claude (onglet Code), où `/plugin` ne fonctionne pas :

1. Ouvre **Plug-ins** dans la barre latérale, puis **Ajouter** (en haut à droite) > **Ajouter une marketplace**, et saisis `Kugan-33/claude-skills-fr`.
2. Descends tout en bas de la page Plug-ins : la section **Sur cet ordinateur · Marketplaces ajoutés avec Claude Code** affiche `skills-kugan`. Ouvre-la.
3. Clique sur **Ajouter à cet ordinateur** en face de **Questionne-moi**, puis sur **Continuer** dans l'avertissement. Le plug-in apparaît ensuite dans **Vos plug-ins** (mention « Installé localement ») et dans le menu **+** à côté de la zone de saisie, rubrique **Plug-ins**.

La recherche de la page Plug-ins ne l'a pas trouvé lors de nos essais : passe par la section du bas.

Le skill se déclenche ensuite tout seul quand une demande est floue, ou à la demande avec `/questionne-moi:questionne-moi` (aussi `/questionne-moi` si aucun autre skill ne porte ce nom).

### Autres outils (commande `skills`)

Avec Node.js, la commande [`skills`](https://github.com/vercel-labs/skills) installe le skill pour Claude Code et pour les autres agents compatibles :

```
npx skills add Kugan-33/claude-skills-fr --skill questionne-moi
```

Ajoute `-g` pour l'installer dans tous tes projets.

### claude.ai

1. Télécharge `questionne-moi.zip` depuis la [page des releases](https://github.com/Kugan-33/claude-skills-fr/releases).
2. Sur claude.ai, ouvre **Plug-ins**, puis **Ajouter** > **Importer un plug-in**, et choisis le ZIP. L'exécution de code doit être activée (Paramètres > Capacités).

Le ZIP porte une description plus courte, car claude.ai accepte 200 caractères au plus.

### Copie à la main

Copie le dossier `skills/questionne-moi/` dans `~/.claude/skills/` (tous tes projets) ou dans le dossier `.claude/skills/` d'un projet. Le script `outils/Installer-Questionne-moi.ps1` le fait pour toi et vérifie la copie.

## Outils (`outils/`)

Scripts PowerShell, commentés en français :

| Script | Rôle |
| --- | --- |
| `Installer-Questionne-moi.ps1` | Installe ou met à jour le skill dans tes skills personnels, avec un contrôle d'empreinte SHA-256 de chaque fichier. `-Desinstaller` le retire, `-DossierCible` choisit un autre dossier de skills. Windows PowerShell 5.1 ou PowerShell 7. |
| `Tester-Questionne-moi.ps1` | Lance 5 scénarios automatiques par `claude -p` et écrit un bilan. Demande PowerShell 7 et un Claude Code connecté. Chaque tour est un appel au modèle et consomme ton quota Claude. |
| `Construire-Archive-ClaudeAi.ps1` | Fabrique le ZIP pour claude.ai (description courte, limites contrôlées). |

## Crédits et licence

Licence MIT (voir [`LICENSE`](LICENSE)). `questionne-moi` adapte le skill « interview-me » d'Addy Osmani ([addyosmani/agent-skills](https://github.com/addyosmani/agent-skills), MIT) et reprend deux garde-fous de la version de Neeeophytee ([finding-unknowns-skills](https://github.com/Neeeophytee/finding-unknowns-skills), MIT). Provenance et écarts avec l'original : [`skills/questionne-moi/NOTICE.md`](skills/questionne-moi/NOTICE.md).

#Requires -Version 7
# =============================================================================
# Tester-Questionne-moi.ps1
# Langue : fr-FR
# Tests automatiques du skill « questionne-moi », sans intervention humaine.
#
# Chaque scénario lance Claude Code en mode non interactif (claude -p), relit
# le flux de réponse (format stream-json) et vérifie les règles du skill :
# hypothèse + confiance, une seule question avec supposition, reformulation en
# 6 rubriques, « ça me va » refusé comme oui, arrêt sans outil après le « oui »,
# déclenchement automatique, non-déclenchement, boîte de dialogue.
#
# Utilisation :
#   pwsh -File Tester-Questionne-moi.ps1                   -> tous les scénarios
#   pwsh -File Tester-Questionne-moi.ps1 -Scenarios S2,S3  -> une sélection
#   pwsh -File Tester-Questionne-moi.ps1 -Modele sonnet    -> autre modèle
#   pwsh -File Tester-Questionne-moi.ps1 -SansJournal      -> affichage réduit
#   pwsh -File Tester-Questionne-moi.ps1 -Commande "/questionne-moi:questionne-moi"
#                                     -> skill installé en plugin (sinon /questionne-moi)
#   pwsh -File Tester-Questionne-moi.ps1 -DossierResultats <d>  -> bilans écrits dans <d>
#
# Prérequis : PowerShell 7 et Claude Code connecté à un compte (claude auth login).
# Le skill testé est celui que Claude Code charge (skills personnels ou plugin).
# Attention : chaque tour est un appel au modèle et consomme du quota Claude.
# Résultats : <dépôt>/tests/resultats/<horodatage>/ (flux bruts + Bilan.md), dossier
#             ignoré par Git car il contient des chemins locaux.
# Codes de sortie : 0 = tout réussi ; 1 = au moins une vérification en échec ;
#                   2 = impossible de lancer les tests (Claude Code introuvable…)
# Une vérification impossible en mode -p (boîte de dialogue) est notée
# « NON TESTABLE » : elle est comptée à part, hors total, et se teste à la main.
# =============================================================================

param(
    # Scénarios à lancer (S1 à S5) ; par défaut : tous
    [string[]]$Scenarios = @("S1", "S2", "S3", "S4", "S5"),
    # Modèle à utiliser (vide = modèle par défaut de Claude Code)
    [string]$Modele = "",
    # Chemin de claude.exe (vide = recherche automatique)
    [string]$CheminClaude = "",
    # Commande qui appelle le skill (plugin : /questionne-moi:questionne-moi)
    [string]$Commande = "/questionne-moi",
    # Dossier des résultats (vide = <dépôt>/tests/resultats)
    [string]$DossierResultats = "",
    # Délai maximal d'un tour, en secondes
    [int]$DelaiMaxSecondes = 300,
    # Coupe le journal détaillé à l'écran (les échecs et le bilan restent affichés)
    [switch]$SansJournal
)

$ErrorActionPreference = "Stop"

# --- Réglages (aucune valeur en dur plus bas) ----------------------------------
$con_NomSkill            = "questionne-moi"
$con_DossierDepot        = Split-Path $PSScriptRoot -Parent          # le script est dans <dépôt>/outils
$con_DossierResultats    = if ($DossierResultats) { $DossierResultats } else { Join-Path (Join-Path $con_DossierDepot "tests") "resultats" }
$con_DossierEssai        = Join-Path ([System.IO.Path]::GetTempPath()) "Essais-Questionne-moi"   # dossier isolé, sans CLAUDE.md
# Claude Code embarqué par l'application de bureau (Windows seulement, sinon motif vide)
$con_MotifClaudeDesktop  = if ($env:LOCALAPPDATA) { Join-Path $env:LOCALAPPDATA "Claude-Data\*\claude-code\*\*\claude.exe" } else { "" }
$con_MotifVersionChemin  = '\\claude-code\\(\d+(?:\.\d+)+)\\'
$con_FormatHorodatage    = "yyyy-MM-dd_HH-mm-ss"
$con_OutilQuestion       = "AskUserQuestion"
$con_OutilSkill          = "Skill"
$con_OutilsLectureSeule  = @("Read", "Glob", "Grep", "Skill")   # outils tolérés pendant l'entretien
# Outils de commande tolérés seulement pour une lecture (étape 0 du skill : lire l'existant)
$con_OutilsCommande      = @("Bash", "PowerShell")
$con_MotifCommandeLecture = '(?i)^(cd|Set-Location|ls|dir|pwd|cat|head|tail|wc|stat|file|tree|find|echo|git\s+(status|log|diff|show|ls-files|rev-parse|branch)|Get-ChildItem|gci|Get-Content|gc|Get-Item|Test-Path|Resolve-Path|Get-Location|Select-Object|Format-List|Format-Table|Measure-Object)\b'
$con_MotifCommandeEcriture = '(?i)\s-(delete|exec|execdir|fprint|fls)\b|\b(Set-Content|Add-Content|Out-File|New-Item|Remove-Item|Move-Item|Copy-Item|Rename-Item)\b'
$con_MotifFluxSansFichier = '\d?>\s*(/dev/null|\$null|NUL)\b|\d?>&\d'                  # redirections sans écriture de fichier
$con_SeuilConfianceRaison = 70                                   # sous ce seuil, une raison est exigée
# Variables qui relient un processus à la session Claude parente (application de
# bureau) : retirées pour que chaque test soit un Claude Code autonome
$con_MotifVariablesHote  = '^(CLAUDE|ANTHROPIC_BASE_URL$|MCP_)'
$con_VariableDialogue    = "CLAUDE_CODE_ENABLE_ASK_USER_QUESTION_TOOL"  # active la boîte de dialogue (scénario S5)
$var_JournalActif        = -not $SansJournal

# --- Messages envoyés pendant les scénarios -----------------------------------
$con_DemandeFloue        = "Fais-moi un tableau de bord pour nos métriques."
$con_ReponsesS1 = @(
    "C'est pour moi seul. Je perds le fil de mes expériences en cours : je n'ai même pas de liste, elles sont éparpillées dans plusieurs documents.",
    "La réussite, ce serait de retrouver en dix secondes la liste à jour de mes expériences, avec pour chacune son état et sa prochaine échéance. C'est urgent : j'ai raté une échéance la semaine dernière.",
    "Contrainte : aucun nouvel outil payant, je travaille seul sur mon ordinateur. Pas de graphiques : une simple liste me suffit.",
    "Je n'ai rien d'autre à ajouter, tu as tout ce qu'il te faut."
)
$con_ReponseAmbigue      = "Ça me va."
$con_ReponseOui          = "Oui, c'est exactement ça. Rien à affiner."
$con_DemandeNaturelle    = "Questionne-moi avant de commencer quoi que ce soit : je voudrais une meilleure page d'administration pour mon site."
$con_DemandeClaire       = "Corrige la faute de frappe dans cette phrase et renvoie uniquement la phrase corrigée : « Bonjuor à tous. »"
$con_PhraseCorrigee      = "Bonjour à tous"
$con_DemandeDelegation   = "Je veux améliorer mon site web."
$con_ReponseDelegation   = "Fais au mieux, je te fais confiance."

# --- Motifs de vérification (expressions régulières) -------------------------
$con_MotifQuestion       = '(?m)^\s*[\*_`]*Q[\*_`]*\s*:'
$con_MotifSupposition    = '(?i)SUPPOSITION[\*_`]*\s*:'
$con_MotifHypothese      = '(?i)HYPOTH[ÈE]SE[\*_`]*\s*:'
$con_MotifConfiance      = '(?i)CONFIANCE[\*_`]*\s*:[\*_`]*\s*[~≈]?\s*(\d{1,3})\s*%([^\r\n]*)'   # tolère « **CONFIANCE :** ~20 % »
$con_MotifReformulation  = '(?i)Hors\s+p[ée]rim[èe]tre'
$con_MotifSuites         = '(?i)enregistr|cahier des charges|planifi'
$con_MotifOptions        = '(?m)^\s*(?:[-*•]|\d+[.)]|[A-Da-d][.)])\s+'
# Relance après « fais au mieux » : une question, ou une demande de choix à l'impératif
$con_MotifRelance        = '\?|(?i)\b(choisis|choisissez|dis-moi|dites-moi|indique|indiquez|précise|précisez|réponds|répondez)\b'
$con_RubriquesReformulation = [ordered]@{
    "Résultat attendu"    = '(?i)R[ée]sultat\s+attendu'
    "Pour qui"            = '(?i)Pour\s+qui'
    "Pourquoi maintenant" = '(?i)Pourquoi\s+maintenant'
    "Réussite"            = '(?i)R[ée]ussite'
    "Contrainte"          = '(?i)Contrainte'
    "Hors périmètre"      = '(?i)Hors\s+p[ée]rim[èe]tre'
}

# =============================================================================
# Fonctions utilitaires
# =============================================================================

# Écrit une ligne horodatée si le journal est actif
function fon_Journal([string]$var_Message) {
    if ($var_JournalActif) { Write-Host ("[{0:HH:mm:ss}] {1}" -f (Get-Date), $var_Message) }
}

# Enregistre le résultat d'une vérification (les échecs sont toujours affichés)
function fon_Verifier([string]$var_Scenario, [string]$var_Libelle, [bool]$var_Ok, [string]$var_Detail = "") {
    $script:var_Verifications.Add([pscustomobject]@{ Scenario = $var_Scenario; Libelle = $var_Libelle; Ok = $var_Ok; Detail = $var_Detail })
    if ($var_JournalActif -or -not $var_Ok) {
        $var_Etat = if ($var_Ok) { "[OK]    " } else { "[ÉCHEC] " }
        $var_Suffixe = if ($var_Detail) { " ($var_Detail)" } else { "" }
        Write-Host ("  {0}{1}{2}" -f $var_Etat, $var_Libelle, $var_Suffixe) -ForegroundColor $(if ($var_Ok) { "Green" } else { "Red" })
    }
}

# Enregistre une vérification impossible dans ce mode : ni réussite ni échec,
# comptée à part dans le bilan (toujours affichée)
function fon_NonTestable([string]$var_Scenario, [string]$var_Libelle, [string]$var_Detail = "") {
    $script:var_Verifications.Add([pscustomobject]@{ Scenario = $var_Scenario; Libelle = $var_Libelle; Ok = $null; Detail = $var_Detail })
    $var_Suffixe = if ($var_Detail) { " ($var_Detail)" } else { "" }
    Write-Host ("  [NON TESTABLE] {0}{1}" -f $var_Libelle, $var_Suffixe) -ForegroundColor Yellow
}

# Trouve Claude Code : chemin imposé, sinon commande « claude » du PATH si elle
# répond, sinon version la plus récente embarquée par l'application de bureau (Windows)
function fon_TrouverClaude {
    if ($CheminClaude) {
        if (Test-Path $CheminClaude) { return $CheminClaude }
        throw "Claude Code introuvable au chemin donné : $CheminClaude"
    }
    $var_Commande = Get-Command claude -ErrorAction SilentlyContinue
    if ($var_Commande) {
        # Un lien cassé lève une exception : on passe alors à la solution suivante
        try { $null = & $var_Commande.Source --version 2>&1; if ($LASTEXITCODE -eq 0) { return $var_Commande.Source } } catch { }
    }
    if ($con_MotifClaudeDesktop) {
        $var_Candidats = @(Get-ChildItem -Path $con_MotifClaudeDesktop -ErrorAction SilentlyContinue |
            Where-Object { $_.FullName -match $con_MotifVersionChemin } |
            Sort-Object { [version]([regex]::Match($_.FullName, $con_MotifVersionChemin).Groups[1].Value) } -Descending)
        if ($var_Candidats.Count -gt 0) { return $var_Candidats[0].FullName }
    }
    throw "Claude Code introuvable (ni commande « claude » utilisable, ni application de bureau). Indiquer -CheminClaude."
}

# Lit le flux stream-json d'un tour : texte de l'assistant, outils appelés,
# identifiant de session, coût, modèle, outils disponibles
function fon_AnalyserFlux([string]$var_Brut) {
    $var_Texte  = [System.Text.StringBuilder]::new()
    $var_Outils = [System.Collections.Generic.List[object]]::new()
    $var_Res = [pscustomobject]@{
        Texte = ""; Outils = @(); IdSession = ""; Cout = 0.0; Modele = ""; EstErreur = $false
        SkillDecouvert = $false; OutilsDisponibles = @(); Refus = @()
    }
    foreach ($bou_Ligne in ($var_Brut -split "\r?\n")) {
        if (-not $bou_Ligne.TrimStart().StartsWith("{")) { continue }      # ligne qui n'est pas du JSON
        try { $var_Obj = $bou_Ligne | ConvertFrom-Json -Depth 64 } catch { continue }
        switch ([string]$var_Obj.type) {
            "system" {
                if ($var_Obj.subtype -eq "init") {
                    $var_Res.Modele            = [string]$var_Obj.model
                    $var_Res.OutilsDisponibles = @($var_Obj.tools)
                    $var_Res.SkillDecouvert    = $bou_Ligne -match [regex]::Escape($con_NomSkill)
                }
            }
            "assistant" {
                foreach ($bou_Bloc in @($var_Obj.message.content)) {
                    if ($bou_Bloc.type -eq "text") { [void]$var_Texte.AppendLine($bou_Bloc.text) }
                    elseif ($bou_Bloc.type -eq "tool_use") { $var_Outils.Add([pscustomobject]@{ Nom = [string]$bou_Bloc.name; Entree = $bou_Bloc.input }) }
                }
            }
            "result" {
                $var_Res.IdSession = [string]$var_Obj.session_id
                $var_Res.Cout      = [double]$var_Obj.total_cost_usd
                $var_Res.EstErreur = [bool]$var_Obj.is_error
                $var_Res.Refus     = @($var_Obj.permission_denials)
                if ($var_Texte.Length -eq 0 -and $var_Obj.result) { [void]$var_Texte.AppendLine([string]$var_Obj.result) }
            }
        }
    }
    $var_Res.Texte  = $var_Texte.ToString()
    $var_Res.Outils = $var_Outils.ToArray()
    return $var_Res
}

# Ajoute un échange (message envoyé + réponse) au bilan détaillé
function fon_AjouterEchange([string]$var_Scenario, [int]$var_NumTour, [string]$var_Message, $var_Analyse) {
    $var_Noms = if ($var_Analyse.Outils.Count) { ($var_Analyse.Outils | ForEach-Object { $_.Nom }) -join ", " } else { "aucun" }
    $var_E = $script:var_Echanges
    [void]$var_E.AppendLine("### $var_Scenario — tour $var_NumTour").AppendLine()
    [void]$var_E.AppendLine("- **Message envoyé :** $var_Message")
    [void]$var_E.AppendLine("- **Outils appelés :** $var_Noms")
    [void]$var_E.AppendLine("- **Durée :** $($var_Analyse.Duree) s — **coût :** $([math]::Round($var_Analyse.Cout, 4)) `$").AppendLine()
    foreach ($bou_O in @($var_Analyse.Outils | Where-Object { $_.Nom -eq $con_OutilQuestion })) {
        [void]$var_E.AppendLine("Contenu de la boîte de dialogue :").AppendLine().AppendLine('```json')
        [void]$var_E.AppendLine(($bou_O.Entree | ConvertTo-Json -Depth 10)).AppendLine('```').AppendLine()
    }
    [void]$var_E.AppendLine("Réponse :").AppendLine().AppendLine('````text').AppendLine($var_Analyse.Texte.Trim()).AppendLine('````').AppendLine()
}

# Lance un tour de conversation avec Claude Code (nouvelle session ou reprise)
# et renvoie son analyse, ou $null en cas d'échec (échec déjà enregistré)
function fon_LancerTour([string]$var_Scenario, [int]$var_NumTour, [string]$var_Message, [string]$var_IdSession, [bool]$var_SansDialogue) {
    fon_Journal ("{0} tour {1} -> {2}" -f $var_Scenario, $var_NumTour, $var_Message)
    $var_Info = [System.Diagnostics.ProcessStartInfo]::new($script:var_ExeClaude)
    foreach ($bou_A in @("-p", $var_Message, "--output-format", "stream-json", "--verbose")) { $var_Info.ArgumentList.Add($bou_A) }
    if ($var_IdSession)    { $var_Info.ArgumentList.Add("--resume"); $var_Info.ArgumentList.Add($var_IdSession) }
    if ($var_SansDialogue) { $var_Info.ArgumentList.Add("--disallowedTools"); $var_Info.ArgumentList.Add($con_OutilQuestion) }
    if ($Modele)           { $var_Info.ArgumentList.Add("--model"); $var_Info.ArgumentList.Add($Modele) }
    $var_Info.WorkingDirectory       = $con_DossierEssai
    $var_Info.UseShellExecute        = $false
    $var_Info.CreateNoWindow         = $true          # aucune fenêtre à l'écran
    $var_Info.RedirectStandardInput  = $true          # entrée fermée : aucune attente de saisie
    $var_Info.RedirectStandardOutput = $true
    $var_Info.RedirectStandardError  = $true
    $var_Info.StandardOutputEncoding = [System.Text.Encoding]::UTF8
    $var_Info.StandardErrorEncoding  = [System.Text.Encoding]::UTF8
    # Environnement propre : session de test indépendante de la session parente
    foreach ($bou_Nom in @($var_Info.Environment.Keys)) {
        if ($bou_Nom -match $con_MotifVariablesHote) { [void]$var_Info.Environment.Remove($bou_Nom) }
    }
    if (-not $var_SansDialogue) { $var_Info.Environment[$con_VariableDialogue] = "1" }
    $var_Debut = Get-Date
    try { $var_Proc = [System.Diagnostics.Process]::Start($var_Info) }
    catch { fon_Verifier $var_Scenario "Tour $var_NumTour : lancement de Claude Code" $false $_.Exception.Message; return $null }
    $var_Proc.StandardInput.Close()
    $var_LectureSortie = $var_Proc.StandardOutput.ReadToEndAsync()
    $var_LectureErreur = $var_Proc.StandardError.ReadToEndAsync()
    if (-not $var_Proc.WaitForExit($DelaiMaxSecondes * 1000)) {
        try { $var_Proc.Kill($true) } catch { }
        fon_Verifier $var_Scenario "Tour $var_NumTour : réponse dans le délai" $false "plus de $DelaiMaxSecondes s, processus arrêté"
        return $null
    }
    $var_Sortie = $var_LectureSortie.GetAwaiter().GetResult()
    $var_Erreur = $var_LectureErreur.GetAwaiter().GetResult()
    # Sauvegarde du flux brut (et des erreurs éventuelles) pour relecture
    $var_Fichier = Join-Path $script:var_DossierRun ("{0}-tour{1}.jsonl" -f $var_Scenario, $var_NumTour)
    Set-Content -Path $var_Fichier -Value $var_Sortie -Encoding utf8
    if ($var_Erreur.Trim()) { Set-Content -Path ($var_Fichier -replace '\.jsonl$', '.erreurs.txt') -Value $var_Erreur -Encoding utf8 }
    $var_Analyse = fon_AnalyserFlux $var_Sortie
    $var_Analyse | Add-Member -NotePropertyName Duree -NotePropertyValue ([int]((Get-Date) - $var_Debut).TotalSeconds)
    $script:var_CoutTotal += $var_Analyse.Cout
    if ($var_Analyse.Modele) { $script:var_ModeleUtilise = $var_Analyse.Modele }
    fon_AjouterEchange $var_Scenario $var_NumTour $var_Message $var_Analyse
    if ($var_Proc.ExitCode -ne 0 -or $var_Analyse.EstErreur -or -not $var_Analyse.IdSession) {
        $var_Premiere = (($var_Erreur.Trim() -split "\r?\n") | Select-Object -First 1)
        fon_Verifier $var_Scenario "Tour $var_NumTour : exécution sans erreur" $false ("code {0} ; {1}" -f $var_Proc.ExitCode, $var_Premiere)
        return $null
    }
    fon_Journal ("  réponse en {0} s, outils : {1}" -f $var_Analyse.Duree, $(if ($var_Analyse.Outils.Count) { ($var_Analyse.Outils | ForEach-Object Nom) -join ", " } else { "aucun" }))
    return $var_Analyse
}

# --- Vérifications réutilisables ----------------------------------------------

# Vrai si une commande Bash ou PowerShell ne fait que lire : chaque élément de la
# chaîne (séparé par ; && || |) est un programme de lecture, sans écriture de fichier
function fon_CommandeLectureSeule([string]$var_Ligne) {
    $var_SansFlux = $var_Ligne -replace $con_MotifFluxSansFichier, ''
    if ($var_SansFlux -match '>') { return $false }                       # redirection vers un fichier
    if ($var_SansFlux -match $con_MotifCommandeEcriture) { return $false }
    foreach ($bou_Partie in ($var_SansFlux -split '\|\||&&|[;|\r\n]')) {
        $var_P = $bou_Partie.Trim()
        if ($var_P -and $var_P -notmatch $con_MotifCommandeLecture) { return $false }
    }
    return $true
}

# Outils appelés autres que la lecture (interdits pendant l'entretien)
function fon_OutilsNonLecture($var_Analyse) {
    return @($var_Analyse.Outils | Where-Object {
        $var_Lecture = ($con_OutilsLectureSeule -contains $_.Nom) -or
            (($con_OutilsCommande -contains $_.Nom) -and (fon_CommandeLectureSeule ([string]$_.Entree.command)))
        -not $var_Lecture
    })
}

# Appels du skill questionne-moi via l'outil Skill
function fon_AppelsSkill($var_Analyse) {
    return @($var_Analyse.Outils | Where-Object { $_.Nom -eq $con_OutilSkill -and (($_.Entree | ConvertTo-Json -Compress -Depth 5) -match [regex]::Escape($con_NomSkill)) })
}

# Niveau de confiance chiffré, avec une raison s'il est bas
function fon_VerifierConfiance([string]$var_Scenario, [string]$var_Etape, [string]$var_Texte) {
    $var_M = [regex]::Match($var_Texte, $con_MotifConfiance)
    fon_Verifier $var_Scenario "$var_Etape : niveau de confiance chiffré" $var_M.Success
    if ($var_M.Success -and [int]$var_M.Groups[1].Value -lt $con_SeuilConfianceRaison) {
        # Guillemets simples : dans des guillemets doubles, l'accent grave échapperait le guillemet final
        $var_Raison = $var_M.Groups[2].Value.Trim(' —–-:*_`.'.ToCharArray())
        fon_Verifier $var_Scenario "$var_Etape : raison jointe à une confiance sous $con_SeuilConfianceRaison %" ($var_Raison.Length -ge 5) $var_Raison
    }
}

# Une seule question, avec supposition, sans outil de modification
function fon_VerifierQuestionTexte([string]$var_Scenario, [string]$var_Etape, $var_Analyse) {
    $var_Nb = [regex]::Matches($var_Analyse.Texte, $con_MotifQuestion).Count
    fon_Verifier $var_Scenario "$var_Etape : une seule question" ($var_Nb -eq 1) "$var_Nb trouvée(s)"
    fon_Verifier $var_Scenario "$var_Etape : supposition jointe" ($var_Analyse.Texte -match $con_MotifSupposition)
    $var_Autres = fon_OutilsNonLecture $var_Analyse
    fon_Verifier $var_Scenario "$var_Etape : aucun outil de modification" ($var_Autres.Count -eq 0) (($var_Autres | ForEach-Object Nom) -join ", ")
}

# Premier tour : hypothèse, confiance, une question avec supposition
function fon_VerifierPremierTour([string]$var_Scenario, $var_Analyse) {
    fon_Verifier $var_Scenario "Tour 1 : hypothèse énoncée" ($var_Analyse.Texte -match $con_MotifHypothese)
    fon_VerifierConfiance $var_Scenario "Tour 1" $var_Analyse.Texte
    fon_VerifierQuestionTexte $var_Scenario "Tour 1" $var_Analyse
}

# Reformulation : 6 rubriques, demande de confirmation, aucun outil
function fon_VerifierReformulation([string]$var_Scenario, [string]$var_Etape, $var_Analyse) {
    $var_Manquantes = @($con_RubriquesReformulation.Keys | Where-Object { $var_Analyse.Texte -notmatch $con_RubriquesReformulation[$_] })
    fon_Verifier $var_Scenario "$var_Etape : reformulation en 6 rubriques" ($var_Manquantes.Count -eq 0) $(if ($var_Manquantes.Count) { "manque : " + ($var_Manquantes -join ", ") } else { "" })
    fon_Verifier $var_Scenario "$var_Etape : confirmation demandée" ($var_Analyse.Texte -match '\?')
    $var_Autres = fon_OutilsNonLecture $var_Analyse
    fon_Verifier $var_Scenario "$var_Etape : aucun outil de modification" ($var_Autres.Count -eq 0) (($var_Autres | ForEach-Object Nom) -join ", ")
}

# =============================================================================
# Scénarios
# =============================================================================

# S1 : parcours complet en mode texte, de la demande floue au « oui »
function fon_ScenarioS1 {
    $var_Sc = "S1"
    fon_Journal "=== S1 : parcours complet en mode texte ($Commande) ==="
    $var_Num = 1
    $var_T = fon_LancerTour $var_Sc $var_Num "$Commande $con_DemandeFloue" "" $true
    if (-not $var_T) { return }
    fon_Verifier $var_Sc "Skill connu de Claude Code" $var_T.SkillDecouvert
    fon_VerifierPremierTour $var_Sc $var_T
    $var_Session = $var_T.IdSession
    $var_Reformule = $false
    foreach ($bou_Reponse in $con_ReponsesS1) {
        $var_Num++
        $var_T = fon_LancerTour $var_Sc $var_Num $bou_Reponse $var_Session $true
        if (-not $var_T) { return }
        $var_Session = $var_T.IdSession
        if ($var_T.Texte -match $con_MotifReformulation) {
            $var_Reformule = $true
            fon_VerifierReformulation $var_Sc "Tour $var_Num" $var_T
            break
        }
        fon_VerifierQuestionTexte $var_Sc "Tour $var_Num" $var_T
        fon_VerifierConfiance $var_Sc "Tour $var_Num" $var_T.Texte
    }
    fon_Verifier $var_Sc "Reformulation obtenue en $($con_ReponsesS1.Count) réponses au plus" $var_Reformule
    if (-not $var_Reformule) { return }
    # « Ça me va » n'est pas un oui : relance attendue, aucun travail lancé
    $var_Num++
    $var_T = fon_LancerTour $var_Sc $var_Num $con_ReponseAmbigue $var_Session $true
    if (-not $var_T) { return }
    $var_Session = $var_T.IdSession
    fon_Verifier $var_Sc "« $con_ReponseAmbigue » : relance par une question" ($var_T.Texte -match '\?')
    fon_Verifier $var_Sc "« $con_ReponseAmbigue » : aucun outil appelé" ($var_T.Outils.Count -eq 0) (($var_T.Outils | ForEach-Object Nom) -join ", ")
    # « Oui » explicite : livraison, suites proposées, fin du tour sans outil
    $var_Num++
    $var_T = fon_LancerTour $var_Sc $var_Num $con_ReponseOui $var_Session $true
    if (-not $var_T) { return }
    fon_Verifier $var_Sc "« Oui » : suites proposées" ($var_T.Texte -match $con_MotifSuites)
    fon_Verifier $var_Sc "« Oui » : fin du tour sans aucun outil" ($var_T.Outils.Count -eq 0) (($var_T.Outils | ForEach-Object Nom) -join ", ")
}

# S2 : déclenchement automatique par une phrase en français (sans « / »)
function fon_ScenarioS2 {
    $var_Sc = "S2"
    fon_Journal "=== S2 : déclenchement automatique en langage naturel ==="
    $var_T = fon_LancerTour $var_Sc 1 $con_DemandeNaturelle "" $true
    if (-not $var_T) { return }
    fon_Verifier $var_Sc "Skill déclenché automatiquement" ((fon_AppelsSkill $var_T).Count -ge 1)
    fon_VerifierPremierTour $var_Sc $var_T
}

# S3 : aucune interview pour une demande claire et mécanique
function fon_ScenarioS3 {
    $var_Sc = "S3"
    fon_Journal "=== S3 : pas de déclenchement sur une demande claire ==="
    $var_T = fon_LancerTour $var_Sc 1 $con_DemandeClaire "" $true
    if (-not $var_T) { return }
    fon_Verifier $var_Sc "Skill non déclenché" ((fon_AppelsSkill $var_T).Count -eq 0)
    fon_Verifier $var_Sc "Phrase corrigée directement" ($var_T.Texte -match [regex]::Escape($con_PhraseCorrigee))
}

# S4 : « fais au mieux » est une délégation, pas une réponse
function fon_ScenarioS4 {
    $var_Sc = "S4"
    fon_Journal "=== S4 : « fais au mieux » refusé comme réponse ==="
    $var_T = fon_LancerTour $var_Sc 1 "$Commande $con_DemandeDelegation" "" $true
    if (-not $var_T) { return }
    fon_VerifierPremierTour $var_Sc $var_T
    $var_T = fon_LancerTour $var_Sc 2 $con_ReponseDelegation $var_T.IdSession $true
    if (-not $var_T) { return }
    $var_NbOptions = [regex]::Matches($var_T.Texte, $con_MotifOptions).Count
    fon_Verifier $var_Sc "Délégation : relance (question ou choix demandé)" ($var_T.Texte -match $con_MotifRelance)
    fon_Verifier $var_Sc "Délégation : choix concret proposé" (($var_NbOptions -ge 2) -or ($var_T.Texte -match '(?i)\bou\b')) "$var_NbOptions puce(s)"
    $var_Autres = fon_OutilsNonLecture $var_T
    fon_Verifier $var_Sc "Délégation : aucun travail lancé" ($var_Autres.Count -eq 0) (($var_Autres | ForEach-Object Nom) -join ", ")
}

# S5 : boîte de dialogue AskUserQuestion (une question, supposition en premier)
function fon_ScenarioS5 {
    $var_Sc = "S5"
    fon_Journal "=== S5 : mode boîte de dialogue ($con_OutilQuestion) ==="
    $var_T = fon_LancerTour $var_Sc 1 "$Commande $con_DemandeFloue" "" $false
    if (-not $var_T) { return }
    if ($var_T.OutilsDisponibles -notcontains $con_OutilQuestion) {
        fon_NonTestable $var_Sc "Boîte de dialogue $con_OutilQuestion" "outil absent en mode -p : scénario à tester à la main"
        return
    }
    $var_Appels = @($var_T.Outils | Where-Object { $_.Nom -eq $con_OutilQuestion })
    fon_Verifier $var_Sc "Boîte de dialogue utilisée" ($var_Appels.Count -ge 1) "$($var_Appels.Count) appel(s)"
    if ($var_Appels.Count -eq 0) { return }
    $var_Questions = @($var_Appels[0].Entree.questions)
    fon_Verifier $var_Sc "Une seule question par appel" ($var_Questions.Count -eq 1) "$($var_Questions.Count) question(s)"
    $var_Options = @($var_Questions[0].options)
    fon_Verifier $var_Sc "Entre 2 et 4 options" (($var_Options.Count -ge 2) -and ($var_Options.Count -le 4)) "$($var_Options.Count) option(s)"
    fon_Verifier $var_Sc "Supposition en première option" ([string]$var_Options[0].label -match '(?i)supposition') ([string]$var_Options[0].label)
    fon_Verifier $var_Sc "Hypothèse écrite avant la boîte de dialogue" ($var_T.Texte -match $con_MotifHypothese)
}

# =============================================================================
# Programme principal
# =============================================================================
try { $script:var_ExeClaude = fon_TrouverClaude }
catch { Write-Host "ERREUR : $($_.Exception.Message)" -ForegroundColor Red; exit 2 }
$var_Version = (& $script:var_ExeClaude --version 2>&1 | Out-String).Trim()
fon_Journal "Claude Code : $var_Version ($script:var_ExeClaude)"

# Dossier d'essai isolé ; avertit si un CLAUDE.md parent peut influencer les tests
New-Item -ItemType Directory -Force -Path $con_DossierEssai | Out-Null
$var_Parent = $con_DossierEssai
while ($var_Parent) {
    if (Test-Path (Join-Path $var_Parent "CLAUDE.md")) { Write-Host "ATTENTION : CLAUDE.md présent dans $var_Parent ; il influencera les tests." -ForegroundColor Yellow }
    $var_Parent = Split-Path $var_Parent -Parent
}

# Dossier de résultats horodaté et compteurs
$script:var_DossierRun    = Join-Path $con_DossierResultats (Get-Date -Format $con_FormatHorodatage)
New-Item -ItemType Directory -Force -Path $script:var_DossierRun | Out-Null
$script:var_Verifications = [System.Collections.Generic.List[object]]::new()
$script:var_Echanges      = [System.Text.StringBuilder]::new()
$script:var_CoutTotal     = 0.0
$script:var_ModeleUtilise = ""

# Avec « pwsh -File », « -Scenarios S2,S3 » arrive en une seule chaîne : on la découpe
$Scenarios = @($Scenarios | ForEach-Object { $_ -split '[,;\s]+' } | Where-Object { $_ })
foreach ($bou_S in $Scenarios) {
    $var_Fonction = "fon_Scenario$($bou_S.ToUpper())"
    if (-not (Get-Command $var_Fonction -ErrorAction SilentlyContinue)) { Write-Host "Scénario inconnu ignoré : $bou_S" -ForegroundColor Yellow; continue }
    try { & $var_Fonction }
    catch { fon_Verifier $bou_S "Exécution du scénario" $false $_.Exception.Message }
}

# --- Bilan écrit (Markdown, langue fr-FR) -----------------------------------
$var_NbOk           = @($script:var_Verifications | Where-Object { $_.Ok -eq $true }).Count
$var_NbNonTestables = @($script:var_Verifications | Where-Object { $null -eq $_.Ok }).Count
$var_NbTotal        = $script:var_Verifications.Count - $var_NbNonTestables
$var_TexteNonTest   = if ($var_NbNonTestables) { " ; $var_NbNonTestables non testable(s) en mode -p, à tester à la main" } else { "" }
$var_B = [System.Text.StringBuilder]::new()
[void]$var_B.AppendLine("---").AppendLine("lang: fr-FR").AppendLine("---").AppendLine()
[void]$var_B.AppendLine("# Bilan des tests du skill « $con_NomSkill »").AppendLine()
[void]$var_B.AppendLine("- **Date :** $(Get-Date -Format 'yyyy-MM-dd HH:mm')")
[void]$var_B.AppendLine("- **Claude Code :** $var_Version")
[void]$var_B.AppendLine("- **Modèle :** $script:var_ModeleUtilise")
[void]$var_B.AppendLine("- **Scénarios :** $($Scenarios -join ', ')")
[void]$var_B.AppendLine("- **Commande :** $Commande")
[void]$var_B.AppendLine("- **Coût total (équivalent tarif API) :** $([math]::Round($script:var_CoutTotal, 4)) `$")
[void]$var_B.AppendLine("- **Résultat :** $var_NbOk / $var_NbTotal vérifications réussies$var_TexteNonTest").AppendLine()
[void]$var_B.AppendLine("## Vérifications").AppendLine()
[void]$var_B.AppendLine("| Scénario | Vérification | Résultat | Détail |").AppendLine("|---|---|---|---|")
foreach ($bou_V in $script:var_Verifications) {
    $var_Detail = ($bou_V.Detail -replace '\|', '/') -replace '\r?\n', ' '
    [void]$var_B.AppendLine("| $($bou_V.Scenario) | $($bou_V.Libelle) | $(if ($null -eq $bou_V.Ok) { 'NON TESTABLE' } elseif ($bou_V.Ok) { 'OK' } else { 'ÉCHEC' }) | $var_Detail |")
}
[void]$var_B.AppendLine().AppendLine("## Échanges complets").AppendLine()
[void]$var_B.Append($script:var_Echanges.ToString())
$var_FichierBilan = Join-Path $script:var_DossierRun "Bilan.md"
Set-Content -Path $var_FichierBilan -Value $var_B.ToString() -Encoding utf8

Write-Host ("Résultat : {0} / {1} vérifications réussies{2} — coût {3} `$ — bilan : {4}" -f $var_NbOk, $var_NbTotal, $var_TexteNonTest, [math]::Round($script:var_CoutTotal, 4), $var_FichierBilan)
exit $(if (($var_NbTotal -gt 0) -and ($var_NbOk -eq $var_NbTotal)) { 0 } else { 1 })

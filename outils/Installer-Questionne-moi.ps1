# =============================================================================
# Installer-Questionne-moi.ps1
# Langue : fr-FR
# Installe (ou désinstalle) le skill « questionne-moi » dans les skills
# personnels de Claude Code, pour qu'il soit disponible dans toutes les sessions.
#
# Source : <dépôt>/skills/questionne-moi/
# Cible  : <configuration de Claude Code>/skills/questionne-moi/
#          (dossier de la variable CLAUDE_CONFIG_DIR si elle est définie, sinon ~/.claude)
#
# Utilisation (Windows PowerShell 5.1 ou PowerShell 7, Windows, macOS ou Linux) :
#   pwsh -File Installer-Questionne-moi.ps1                     -> installe / met à jour
#   pwsh -File Installer-Questionne-moi.ps1 -Desinstaller       -> retire le skill installé
#   pwsh -File Installer-Questionne-moi.ps1 -DossierCible <d>   -> utilise le dossier de skills <d>
#                                      (exemple : <projet>/.claude/skills pour un seul projet)
#   pwsh -File Installer-Questionne-moi.ps1 -SansJournal        -> sans affichage détaillé
#
# Codes de sortie : 0 = succès ; 1 = source introuvable ; 2 = copie ou contrôle
# d'intégrité en échec ; 3 = désinstallation en échec.
# =============================================================================

param(
    # Retire le skill installé au lieu de l'installer
    [switch]$Desinstaller,
    # Dossier de skills à utiliser (vide = skills personnels de Claude Code)
    [string]$DossierCible = "",
    # Coupe le journal détaillé (les erreurs restent affichées)
    [switch]$SansJournal
)

# --- Réglages (aucune valeur en dur plus bas) --------------------------------
$con_NomSkill            = "questionne-moi"
$con_SousDossierSkills   = "skills"                          # dans le dépôt comme dans la configuration
$con_DossierConfigDefaut = Join-Path $HOME ".claude"         # configuration par défaut de Claude Code
$con_VariableConfig      = "CLAUDE_CONFIG_DIR"               # la remplace si elle est définie
$con_FichiersSkill       = @("SKILL.md", "LICENSE.txt", "NOTICE.md")
$con_AlgoEmpreinte       = "SHA256"
$con_LongueurEmpreinte   = 12                                # caractères d'empreinte affichés
$var_JournalActif        = -not $SansJournal

$ErrorActionPreference = "Stop"

# Source : le script est rangé dans <dépôt>/outils, le skill dans <dépôt>/skills/<nom>
$con_DossierDepot  = Split-Path $PSScriptRoot -Parent
$con_DossierSource = Join-Path (Join-Path $con_DossierDepot $con_SousDossierSkills) $con_NomSkill

# Cible : le dossier demandé, sinon les skills personnels de Claude Code
$var_DossierConfig = [Environment]::GetEnvironmentVariable($con_VariableConfig)
if (-not $var_DossierConfig) { $var_DossierConfig = $con_DossierConfigDefaut }
$var_DossierSkills = if ($DossierCible) { $DossierCible } else { Join-Path $var_DossierConfig $con_SousDossierSkills }
$con_DossierCible  = Join-Path $var_DossierSkills $con_NomSkill

# --- Journal : écrit les étapes si le journal est actif ----------------------
function fon_Journal([string]$var_Message) {
    if ($var_JournalActif) { Write-Host ("[{0:HH:mm:ss}] {1}" -f (Get-Date), $var_Message) }
}

# --- Erreur : affiche toujours le message, puis quitte avec le code donné ----
function fon_Echec([string]$var_Message, [int]$var_Code) {
    Write-Host "ERREUR : $var_Message" -ForegroundColor Red
    exit $var_Code
}

# --- Désinstallation ---------------------------------------------------------
if ($Desinstaller) {
    if (-not (Test-Path $con_DossierCible)) {
        fon_Journal "Rien à désinstaller : $con_DossierCible n'existe pas."
        exit 0
    }
    try {
        # Seuls les fichiers connus du skill sont retirés, puis le dossier s'il est vide
        foreach ($bou_F in $con_FichiersSkill) {
            $var_Chemin = Join-Path $con_DossierCible $bou_F
            if (Test-Path $var_Chemin) { Remove-Item $var_Chemin -Force; fon_Journal "Retiré : $var_Chemin" }
        }
        if (-not (Get-ChildItem $con_DossierCible -Force)) { Remove-Item $con_DossierCible -Force }
        fon_Journal "Skill « $con_NomSkill » désinstallé."
        exit 0
    } catch {
        fon_Echec "désinstallation impossible ($($_.Exception.Message))." 3
    }
}

# --- Installation : contrôle de la source -------------------------------------
fon_Journal "Source : $con_DossierSource"
fon_Journal "Cible  : $con_DossierCible"
foreach ($bou_F in $con_FichiersSkill) {
    if (-not (Test-Path (Join-Path $con_DossierSource $bou_F))) {
        fon_Echec "fichier source manquant : $(Join-Path $con_DossierSource $bou_F)" 1
    }
}

# --- Copie puis contrôle d'intégrité (empreinte identique source / cible) ----
try {
    New-Item -ItemType Directory -Force -Path $con_DossierCible | Out-Null
    foreach ($bou_F in $con_FichiersSkill) {
        $var_Src = Join-Path $con_DossierSource $bou_F
        $var_Dst = Join-Path $con_DossierCible $bou_F
        Copy-Item -Path $var_Src -Destination $var_Dst -Force
        $var_EmpSrc = (Get-FileHash $var_Src -Algorithm $con_AlgoEmpreinte).Hash
        $var_EmpDst = (Get-FileHash $var_Dst -Algorithm $con_AlgoEmpreinte).Hash
        if ($var_EmpSrc -ne $var_EmpDst) { fon_Echec "empreinte différente après copie : $bou_F" 2 }
        fon_Journal ("Copié et vérifié : {0} ({1}…)" -f $bou_F, $var_EmpDst.Substring(0, $con_LongueurEmpreinte))
    }
} catch {
    fon_Echec "copie impossible ($($_.Exception.Message))." 2
}

fon_Journal "Skill « $con_NomSkill » installé. Dans Claude Code : /$con_NomSkill (ou /reload-skills s'il n'apparaît pas)."
exit 0

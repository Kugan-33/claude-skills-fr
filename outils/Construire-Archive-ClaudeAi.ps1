# =============================================================================
# Construire-Archive-ClaudeAi.ps1
# Langue : fr-FR
# Fabrique l'archive ZIP d'un skill du catalogue, prête à importer sur claude.ai.
#
# claude.ai limite la description d'un skill à 200 caractères : l'archive reçoit
# la description courte définie plus bas ($con_DescriptionsCourtes) ; le reste
# du skill est copié à l'identique. L'archive contient le dossier du skill à sa
# racine (<skill>/SKILL.md), comme claude.ai l'attend.
#
# Utilisation (Windows PowerShell 5.1 ou PowerShell 7, Windows, macOS ou Linux) :
#   pwsh -File Construire-Archive-ClaudeAi.ps1                     -> skill questionne-moi
#   pwsh -File Construire-Archive-ClaudeAi.ps1 -Skill <nom>        -> autre skill du catalogue
#   pwsh -File Construire-Archive-ClaudeAi.ps1 -DossierSortie <d>  -> archive écrite dans <d>
#   pwsh -File Construire-Archive-ClaudeAi.ps1 -SansJournal        -> sans affichage détaillé
#
# Résultat : <dépôt>/dist/<skill>.zip (dossier ignoré par Git, archive jointe
#            aux releases GitHub).
# Codes de sortie : 0 = succès ; 1 = source introuvable ou incomplète ;
#                   2 = règle de claude.ai ou de la norme non respectée ;
#                   3 = écriture ou relecture de l'archive en échec.
# =============================================================================

param(
    # Nom du skill (dossier <dépôt>/skills/<nom>)
    [string]$Skill = "questionne-moi",
    # Dossier où écrire l'archive (vide = <dépôt>/dist)
    [string]$DossierSortie = "",
    # Coupe le journal détaillé (les erreurs et avertissements restent affichés)
    [switch]$SansJournal
)

$ErrorActionPreference = "Stop"

# --- Réglages (aucune valeur en dur plus bas) --------------------------------
# Description courte de chaque skill pour claude.ai (200 caractères au plus)
$con_DescriptionsCourtes = @{
    "questionne-moi" = "Clarifie une demande floue : une question à la fois avec une supposition, jusqu'à ~95 % de confiance, puis reformulation validée par un « oui » avant tout plan. Déclencheur : questionne-moi."
}
$con_LongueurMaxDescription = 200                         # limite de claude.ai (aide officielle)
$con_LongueurMaxNom         = 64                          # limite de la norme ouverte des skills
$con_MotifNom               = '^[a-z0-9]+(-[a-z0-9]+)*$'  # minuscules, chiffres, tirets simples
$con_MotsReserves           = @("anthropic", "claude")    # interdits dans le nom d'un skill
$con_MotifBaliseXml         = '[<>]'                      # balises XML interdites dans la description
$con_FichierSkill           = "SKILL.md"
$con_SousDossierSkills      = "skills"
$con_SousDossierSortie      = "dist"
$con_ExtensionArchive       = ".zip"
$con_SeparateurArchive      = "/"                         # séparateur des chemins dans un ZIP
$con_DelimiteurEnTete       = "---"                       # début et fin de l'en-tête YAML
$con_CleDescription         = "description:"
$con_CleNom                 = "name:"
$con_AlgoEmpreinte          = "SHA256"
$var_JournalActif           = -not $SansJournal

$con_DossierDepot  = Split-Path $PSScriptRoot -Parent     # le script est dans <dépôt>/outils
$con_DossierSource = Join-Path (Join-Path $con_DossierDepot $con_SousDossierSkills) $Skill
$var_DossierSortie = if ($DossierSortie) { $DossierSortie } else { Join-Path $con_DossierDepot $con_SousDossierSortie }
$con_CheminArchive = Join-Path $var_DossierSortie ($Skill + $con_ExtensionArchive)
$con_EncodageSansBom = New-Object System.Text.UTF8Encoding($false)

# Bibliothèques ZIP de .NET (déjà chargées sous PowerShell 7, nécessaires sous 5.1)
Add-Type -AssemblyName System.IO.Compression
Add-Type -AssemblyName System.IO.Compression.FileSystem

# --- Journal : écrit les étapes si le journal est actif ----------------------
function fon_Journal([string]$var_Message) {
    if ($var_JournalActif) { Write-Host ("[{0:HH:mm:ss}] {1}" -f (Get-Date), $var_Message) }
}

# --- Avertissement : toujours affiché, n'arrête pas le script ----------------
function fon_Avertir([string]$var_Message) {
    Write-Host "ATTENTION : $var_Message" -ForegroundColor Yellow
}

# --- Erreur : affiche toujours le message, puis quitte avec le code donné ----
function fon_Echec([string]$var_Message, [int]$var_Code) {
    Write-Host "ERREUR : $var_Message" -ForegroundColor Red
    exit $var_Code
}

# --- Valeur d'une clé de l'en-tête YAML (sur une seule ligne) ----------------
function fon_ValeurEnTete([string[]]$var_LignesEnTete, [string]$var_Cle) {
    $var_Lignes = @($var_LignesEnTete | Where-Object { $_.StartsWith($var_Cle) })
    if ($var_Lignes.Count -ne 1) { return $null }
    return $var_Lignes[0].Substring($var_Cle.Length).Trim().Trim('"').Trim("'")
}

# =============================================================================
# 1. Contrôle de la source
# =============================================================================
$var_CheminSkillMd = Join-Path $con_DossierSource $con_FichierSkill
fon_Journal "Source : $con_DossierSource"
if (-not (Test-Path $var_CheminSkillMd)) { fon_Echec "fichier introuvable : $var_CheminSkillMd" 1 }

# Lecture en UTF-8, fins de ligne ramenées à LF (forme attendue par claude.ai)
$var_Texte = [IO.File]::ReadAllText($var_CheminSkillMd, $con_EncodageSansBom) -replace "`r`n", "`n"
$var_Lignes = $var_Texte -split "`n"
if ($var_Lignes[0] -ne $con_DelimiteurEnTete) { fon_Echec "$con_FichierSkill ne commence pas par un en-tête YAML ($con_DelimiteurEnTete)." 1 }
$var_FinEnTete = [Array]::IndexOf($var_Lignes, $con_DelimiteurEnTete, 1)
if ($var_FinEnTete -lt 0) { fon_Echec "fin de l'en-tête YAML introuvable dans $con_FichierSkill." 1 }
$var_LignesEnTete = $var_Lignes[1..($var_FinEnTete - 1)]

# =============================================================================
# 2. Contrôle des règles (norme ouverte des skills et claude.ai)
# =============================================================================
$var_Nom = fon_ValeurEnTete $var_LignesEnTete $con_CleNom
if (-not $var_Nom) { fon_Echec "champ « name » absent ou en double dans l'en-tête." 2 }
if ($var_Nom -ne $Skill) { fon_Echec "le nom « $var_Nom » diffère du nom du dossier « $Skill »." 2 }
if ($var_Nom.Length -gt $con_LongueurMaxNom) { fon_Echec "nom trop long ($($var_Nom.Length) caractères, $con_LongueurMaxNom au plus)." 2 }
if ($var_Nom -notmatch $con_MotifNom) { fon_Echec "nom « $var_Nom » invalide : minuscules, chiffres et tirets simples seulement." 2 }
foreach ($bou_Mot in $con_MotsReserves) {
    if ($var_Nom -match [regex]::Escape($bou_Mot)) { fon_Echec "le nom « $var_Nom » contient le mot réservé « $bou_Mot »." 2 }
}

if (-not $con_DescriptionsCourtes.ContainsKey($Skill)) {
    fon_Echec "aucune description courte définie pour « $Skill » : l'ajouter dans `$con_DescriptionsCourtes en tête du script." 2
}
$var_Courte = $con_DescriptionsCourtes[$Skill]
$var_NbCaracteres = $var_Courte.Length
$var_NbOctets = $con_EncodageSansBom.GetByteCount($var_Courte)
fon_Journal "Description courte : $var_NbCaracteres caractères, $var_NbOctets octets."
if ($var_NbCaracteres -eq 0 -or $var_NbCaracteres -gt $con_LongueurMaxDescription) {
    fon_Echec "description courte de $var_NbCaracteres caractères ($con_LongueurMaxDescription au plus pour claude.ai)." 2
}
if ($var_Courte -match $con_MotifBaliseXml -or $var_Courte -match "[`r`n]") {
    fon_Echec "la description courte ne doit contenir ni balise XML (< >) ni saut de ligne." 2
}
if ($var_NbOctets -gt $con_LongueurMaxDescription) {
    # claude.ai ne précise pas s'il compte en caractères ou en octets : prudence
    fon_Avertir "la description courte dépasse $con_LongueurMaxDescription octets ($var_NbOctets) ; à raccourcir si claude.ai la refuse."
}

# =============================================================================
# 3. Remplacement de la description (une seule ligne dans l'en-tête)
# =============================================================================
$var_IndexDescription = @(for ($bou_I = 1; $bou_I -lt $var_FinEnTete; $bou_I++) { if ($var_Lignes[$bou_I].StartsWith($con_CleDescription)) { $bou_I } })
if ($var_IndexDescription.Count -ne 1) { fon_Echec "champ « description » absent ou en double dans l'en-tête." 2 }
$var_LigneSuivante = $var_Lignes[$var_IndexDescription[0] + 1]
if ($var_IndexDescription[0] + 1 -lt $var_FinEnTete -and $var_LigneSuivante -match '^\s') {
    fon_Echec "la description s'étend sur plusieurs lignes : ce script attend une description sur une seule ligne." 2
}
# Chaîne YAML entre guillemets doubles : barres obliques inverses et guillemets échappés
$var_Echappee = $var_Courte.Replace('\', '\\').Replace('"', '\"')
$var_Lignes[$var_IndexDescription[0]] = $con_CleDescription + ' "' + $var_Echappee + '"'
$var_TexteArchive = $var_Lignes -join "`n"

# =============================================================================
# 4. Écriture de l'archive : <skill>/... à la racine, chemins séparés par « / »
# =============================================================================
try {
    New-Item -ItemType Directory -Force -Path $var_DossierSortie | Out-Null
    if (Test-Path $con_CheminArchive) { Remove-Item $con_CheminArchive -Force }
    $var_Flux = [IO.File]::Open($con_CheminArchive, [IO.FileMode]::CreateNew)
    $var_Zip = New-Object System.IO.Compression.ZipArchive($var_Flux, [System.IO.Compression.ZipArchiveMode]::Create)
    try {
        # Fichiers du skill, sans les fichiers cachés (.DS_Store, etc.)
        $var_Fichiers = @(Get-ChildItem -Path $con_DossierSource -File -Recurse | Where-Object { -not $_.Name.StartsWith(".") } | Sort-Object FullName)
        foreach ($bou_F in $var_Fichiers) {
            $var_Relatif = $bou_F.FullName.Substring($con_DossierSource.Length).TrimStart('\', '/') -replace '\\', $con_SeparateurArchive
            $var_NomEntree = $Skill + $con_SeparateurArchive + $var_Relatif
            $var_Entree = $var_Zip.CreateEntry($var_NomEntree, [System.IO.Compression.CompressionLevel]::Optimal)
            $var_FluxEntree = $var_Entree.Open()
            try {
                $var_Octets = if ($var_Relatif -eq $con_FichierSkill) { $con_EncodageSansBom.GetBytes($var_TexteArchive) } else { [IO.File]::ReadAllBytes($bou_F.FullName) }
                $var_FluxEntree.Write($var_Octets, 0, $var_Octets.Length)
            } finally { $var_FluxEntree.Dispose() }
            fon_Journal "Ajouté : $var_NomEntree"
        }
    } finally {
        $var_Zip.Dispose()
        $var_Flux.Dispose()
    }
} catch {
    fon_Echec "écriture de l'archive impossible ($($_.Exception.Message))." 3
}

# =============================================================================
# 5. Relecture de contrôle : SKILL.md présent au bon endroit, description courte
# =============================================================================
try {
    $var_Lecture = [System.IO.Compression.ZipFile]::OpenRead($con_CheminArchive)
    try {
        $var_EntreeSkill = $var_Lecture.GetEntry($Skill + $con_SeparateurArchive + $con_FichierSkill)
        if (-not $var_EntreeSkill) { fon_Echec "relecture : $Skill/$con_FichierSkill absent de l'archive." 3 }
        $var_Lecteur = New-Object System.IO.StreamReader($var_EntreeSkill.Open(), $con_EncodageSansBom)
        try { $var_Relu = $var_Lecteur.ReadToEnd() } finally { $var_Lecteur.Dispose() }
        if (-not $var_Relu.Contains($var_Echappee)) { fon_Echec "relecture : description courte introuvable dans l'archive." 3 }
        $var_NbEntrees = $var_Lecture.Entries.Count
    } finally { $var_Lecture.Dispose() }
} catch {
    fon_Echec "relecture de l'archive impossible ($($_.Exception.Message))." 3
}

$var_Empreinte = (Get-FileHash $con_CheminArchive -Algorithm $con_AlgoEmpreinte).Hash
$var_Taille = (Get-Item $con_CheminArchive).Length
fon_Journal "Archive prête : $con_CheminArchive ($var_NbEntrees fichiers, $var_Taille octets)"
fon_Journal "Empreinte $con_AlgoEmpreinte : $var_Empreinte"
exit 0

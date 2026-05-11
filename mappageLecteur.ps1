<#
Auteur : MOUSSA Soihiroudine

# =============================================
# Script : Map-NetworkDrives.ps1
# Description : Mappe automatiquement des partages réseau
# =============================================

Version 1.0
#>


$DOMAIN = "TECNOCOP"
$SERVER1 = "srv-win-1"
$DOSSIER = "MonDossierPartage"
$LECTEUR_Z = "Z"
#$GROUPE = ""
$UTILISATEUR = "soi.mou"

# Définir vos partages ici, c'est une liste qui va avoir comme valeur des dictionnaires
$NetworkShares = @(
    @{Drive=$LECTEUR_Z; Path="\\$SERVER1\$DOSSIER"; User="$DOMAIN\$UTILISATEUR"; Password=""}
   # @{Drive="Y"; Path="\\Serveur2\Partage2"; User=$null; Password=$null}
   # @{Drive="X"; Path="\\Serveur3\Partage3"; User="DOMAIN\User2"; Password="MotDePasse2"}
)

# Pour chaque partage existant dans notre variable $NetworkShares, nous allons les mappé
foreach ($share in $NetworkShares) {
    $driveLetter = $share.Drive # La lettre du lecteur
    $path       = $share.Path # Le chemin du réseau
    $user       = $share.User # L'utilisateur 
    $password   = $share.Password # Le mot de passe

    # Vérifier si le lecteur est déjà mappé
    # si le lecteur est existant plus besoin d'y touché on passe au suivant
    if (Get-PSDrive -Name $driveLetter -ErrorAction SilentlyContinue) {
        Write-Host "Le lecteur $driveLetter est déjà mappé. Il sera d'abord supprimé..."
        # Dans l'actuelle il supprime le lecteur quand il passe dans ce block
        # Remove-PSDrive -Name $driveLetter -Force
    }

    #ANCHOR Adapter le script pour que ça soit un groupe qui est ajouter dans le lecteur et non un utilisateur
    try {
        if ($user -and $password) {
            # Créer les informations d'identification
            $securePass = ConvertTo-SecureString $password -AsPlainText -Force
            $cred = New-Object System.Management.Automation.PSCredential ($user, $securePass)

            # Mapper le lecteur avec identifiants
            New-PSDrive -Name $driveLetter -PSProvider FileSystem -Root $path -Credential $cred -Persist
        } else {
            # Mapper le lecteur sans identifiants
            New-PSDrive -Name $driveLetter -PSProvider FileSystem -Root $path -Persist
        }

        Write-Host "✅ Lecteur $driveLetter mappé vers $path avec succès !"
    } catch {
        Write-Host "❌ Erreur lors du mappage du lecteur $driveLetter vers $path : $_"
    }
}

# Afficher tous les lecteurs mappés
Write-Host "`nLecteurs actuellement mappés :"
Get-PSDrive -PSProvider FileSystem | Format-Table Name, Root, Description

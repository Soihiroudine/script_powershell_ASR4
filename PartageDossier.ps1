<#

Auteur : MOUSSA Soihiroudine
Description : Mise en place de partage de fichier dans notre AD pour nos utilisateur

Version : 1.0
#>

$DOMAIN = "TECHNOCOP"

# Définir le chemin du dossier à partager
$FolderPath = "C:\Partages\MonDossier"

# Définir le nom du partage
$ShareName = "MonDossierPartage"

# Définir la description du partage
$ShareDescription = "Partage pour utilisateurs du domaine"

# Définir les utilisateurs ou groupes avec les permissions
# Exemple : "DOMAIN\GroupeNom" ou "DOMAIN\NomUtilisateur"
#ANCHOR - Objectif récuperer les information des groupes et leurs permissions
$Permissions = @(
    @{Name="$DOMAIN\soi.mou"; Access="Read"},       # Permission lecture seule
    @{Name="$DOMAIN\Administrateur"; Access="FullControl"}      # Permission contrôle total
)

# Créer le dossier s'il n'existe pas
if (!(Test-Path -Path $FolderPath)) {
    New-Item -Path $FolderPath -ItemType Directory -Force
    Write-Host "Dossier créé à l'emplacement : $FolderPath" -ForegroundColor Green
}

# Une Variable qui va avoir pour rôle de vérifier que le dossier partager Existe
$DossierExiste = 0

# Créer le partage réseau
if (!(Get-SmbShare -Name $ShareName -ErrorAction SilentlyContinue)) {
    try {
        New-SmbShare -Name $ShareName -Path $FolderPath -Description $ShareDescription -FullAccess "Administrateur" -ReadAccess "Users" -ErrorAction Stop
        Write-Host "Partage '$ShareName' créé pour le dossier $FolderPath" -ForegroundColor Green
        $Existe = $Existe + 1
    }catch {
        Write-Host "Erreur dans la création de dossier" -ForegroundColor Red
        $DossierExiste = 0
    }
    
} else {
    Write-Host "Le partage '$ShareName' existe déjà" -ForegroundColor DarkGreen
    $DossierExiste = $DossierExiste + 1
}

if ($DossierExiste -gt 0) {
    # Ajouter les permissions pour chaque utilisateur ou groupe
    foreach ($perm in $Permissions) {
        $name = $perm.Name
        $access = $perm.Access

        try {
            switch ($access) {
                "FullControl" { Grant-SmbShareAccess -Name $ShareName -AccountName $name -AccessRight Full -Force -ErrorAction Stop }
                "Read"        { Grant-SmbShareAccess -Name $ShareName -AccountName $name -AccessRight Read -Force -ErrorAction Stop }
                default       { throw "Type de permission non supporté : $access" }
            }
            Write-Host "Permission '$access' accordée à $name" -ForegroundColor Green
            Write-Host ""
        } catch {
            Write-Host "Erreur pour $name : $_" -ForegroundColor Red
        }
    }

    # Afficher les permissions du partage
    Get-SmbShareAccess -Name $ShareName | Format-Table

    Write-Host "Le partage du dossier est configuré avec succès !" -ForegroundColor Green
}else {
    Write-Host "Le dossier n'existe pas" -ForegroundColor Red
}
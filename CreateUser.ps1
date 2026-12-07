<#

CreateUser

Auteur : Moussa Soihiroudine

Le script va Créer Un utilisateur dans notre domaine active directory

version 1.2
#>

# Fonction pour savoir qu'un utilisateur est existant
#NOTE - On va ajouter plus d'information en utilsant le nom et prenom de l'utilisateur pour éviter les doublons
function UserExist {
    param ( [string]$User)
    return ($null -ne (Get-ADUser -Filter { samAccountName -like $User })) # Il retourne $true si l'utilisateur existe et $false si il n'existe pas
}

# On demande le nom et prénom
$Nom = Read-Host "Nom "
$Prenom = Read-Host "Prenom "
$Password = Read-Host "Mot de passe " -AsSecureString


# Le login
$Login = ($Prenom.Substring(0, 3) + "." + $Nom.Substring(0, 3)).ToLower()

# Affichage
Write-Host ""
Write-Host "Votre Login Générer" -ForegroundColor Green
Write-Host "Login : $Login" -ForegroundColor Green
Write-Host ""

if (UserExist -User $Login) {
    Write-Host "$Login - Existe" -ForegroundColor Green
}else {
    Write-Host "$Login - n'existe pas" -ForegroundColor Cyan
    Write-Host "Création Utilisateur...." -ForegroundColor Cyan
    # On va créer un utilisateur dans l'active directory
    try {
        # Ajout d'un utilisateur dans l'AD"
        New-ADUser -Name "$Prenom $Nom" -GivenName $Prenom -Surname $Nom -SamAccountName $Login -AccountPassword (ConvertTo-SecureString $Password -AsPlainText -Force) -Enabled $true -ChangePasswordAtLogon $false -ErrorAction Stop
    
        Write-Host ""
        Write-Host "Création de nom dans AD : Réussie" -ForegroundColor Green
    }catch {
        Write-Host "Erreur dans l'utilisateur" -ForegroundColor Red
    }
}




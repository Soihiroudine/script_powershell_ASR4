<#
Auteur : Moussa Soihiroudine
Description :
 - Importer des utilisateurs depuis un fichier CSV pour les créer dans l'Active Directory
 - Ajouter chaque utilisateur aux groupes indiqués
 - Appliquer des permissions sur un partage réseau existant
 - Générer une liste des utilisateurs créés ou traités dans une OU

Fichier CSV attendu :
 SamAccountName,GivenName,Surname,DisplayName,UserPrincipalName,Password,OU,Groups,ShareAccess
 Exemple :
  john.doe,John,Doe,John Doe,john.doe@domain.local,P@ssw0rd123!,OU=Utilisateurs,DC=domain,DC=local,"Groupe1;Groupe2",Read

Version : 1.1
#>

# Paramètres du script
param(
    [Parameter(Mandatory=$true)]
    [string]$CsvPath,

    [string]$DefaultOU = "OU=Utilisateurs,DC=domain,DC=local",

    [string]$ShareName = "MonDossierPartage",

    [ValidateSet("Read","FullControl")]
    [string]$DefaultShareAccess = "Read"
)

function Write-Info {
    param([string]$Message)
    Write-Host $Message -ForegroundColor Cyan
}

function Write-Success {
    param([string]$Message)
    Write-Host $Message -ForegroundColor Green
}

function Write-ErrorMsg {
    param([string]$Message)
    Write-Host $Message -ForegroundColor Red
}

# Verification du module ActiveDirectory
if (!(Get-Module -ListAvailable -Name ActiveDirectory)) {
    Write-ErrorMsg "Module ActiveDirectory introuvable. Installez RSAT ou importez le module ActiveDirectory."
    exit 1
}

# Initialisation du module ActiveDirectory
Import-Module ActiveDirectory -ErrorAction Stop

if (!(Test-Path $CsvPath)) {
    Write-ErrorMsg "Le fichier CSV '$CsvPath' est introuvable."
    exit 1
}

# Domines le nom de domaine pour construire les UPN
$Domain = $null
try {
    $Domain = (Get-ADDomain).DNSRoot
} catch {
    if ($env:USERDNSDOMAIN) {
        $Domain = $env:USERDNSDOMAIN
    }
}

# Verification du domaine
if (-not $Domain) {
    Write-ErrorMsg "Impossible de déterminer le domaine. Vérifiez votre connexion au domaine."
    exit 1
}

# utilisateur pour stocker les utilisateurs créés ou traités
$CreatedUsers = @()
$Csv = Import-Csv -Path $CsvPath -Delimiter ',' -ErrorAction Stop

# Pour chaque utilisateur dans le CSV, on va le traiter
foreach ($user in $Csv) {
    $givenName = $user.GivenName
    $surname = $user.Surname
    if (-not $givenName -or -not $surname) {
        Write-ErrorMsg "Ligne CSV invalide : GivenName et Surname sont requis."
        continue
    }

    $sam = if ($user.SamAccountName) { $user.SamAccountName.Trim() } else { ($givenName.Substring(0,1) + $surname).ToLower() }
    $displayName = if ($user.DisplayName) { $user.DisplayName.Trim() } else { "$givenName $surname" }
    $upn = if ($user.UserPrincipalName) { $user.UserPrincipalName.Trim() } else { "$sam@$Domain" }
    $password = if ($user.Password) { $user.Password } else { "P@ssw0rd123!" }
    $ouPath = if ($user.OU) { $user.OU.Trim() } else { $DefaultOU }
    $groups = if ($user.Groups) { $user.Groups -split ';' | ForEach-Object { $_.Trim() } | Where-Object { $_ } } else { @() }
    $shareAccess = if ($user.ShareAccess) { $user.ShareAccess.Trim() } else { $DefaultShareAccess }

    Write-Info "Traitement de l'utilisateur: $displayName ($sam) dans OU='$ouPath'"

    $adUser = Get-ADUser -Filter { SamAccountName -eq $sam } -ErrorAction SilentlyContinue
    if ($adUser) {
        Write-Info "L'utilisateur '$sam' existe déjà."
    } else {
        try {
            $securePassword = ConvertTo-SecureString $password -AsPlainText -Force
            New-ADUser \
                -Name $displayName \
                -GivenName $givenName \
                -Surname $surname \
                -SamAccountName $sam \
                -UserPrincipalName $upn \
                -DisplayName $displayName \
                -AccountPassword $securePassword \
                -Path $ouPath \
                -Enabled $true \
                -ChangePasswordAtLogon $false \
                -ErrorAction Stop

            Write-Success "Utilisateur '$sam' créé avec succès."
            $adUser = Get-ADUser -Identity $sam
        } catch {
            Write-ErrorMsg "Échec de création de '$sam' : $_"
            continue
        }
    }

    foreach ($group in $groups) {
        if (-not (Get-ADGroup -Identity $group -ErrorAction SilentlyContinue)) {
            Write-ErrorMsg "Groupe '$group' introuvable."
            continue
        }

        try {
            Add-ADGroupMember -Identity $group -Members $sam -ErrorAction Stop
            Write-Success "Ajout de '$sam' au groupe '$group'."
        } catch {
            Write-ErrorMsg "Erreur lors de l'ajout de '$sam' au groupe '$group' : $_"
        }
    }

    if ($ShareName) {
        try {
            if (-not (Get-SmbShare -Name $ShareName -ErrorAction SilentlyContinue)) {
                Write-ErrorMsg "Le partage réseau '$ShareName' est introuvable."
            } else {
                $accountName = "$Domain\$sam"
                switch ($shareAccess) {
                    "FullControl" {
                        Grant-SmbShareAccess -Name $ShareName -AccountName $accountName -AccessRight Full -Force -ErrorAction Stop
                    }
                    "Read" {
                        Grant-SmbShareAccess -Name $ShareName -AccountName $accountName -AccessRight Read -Force -ErrorAction Stop
                    }
                    default {
                        Write-ErrorMsg "Type d'accès '$shareAccess' invalide pour le partage."
                    }
                }
                Write-Success "Permission '$shareAccess' accordée à '$accountName' sur le partage '$ShareName'."
            }
        } catch {
            Write-ErrorMsg "Échec permissions partage pour '$sam' : $_"
        }
    }

    $CreatedUsers += [pscustomobject]@{
        SamAccountName = $sam
        GivenName = $givenName
        Surname = $surname
        DisplayName = $displayName
        UserPrincipalName = $upn
        OU = $ouPath
        Groups = ($groups -join ';')
        ShareAccess = $shareAccess
    }
}

if ($CreatedUsers.Count -gt 0) {
    Write-Host "`nListe des utilisateurs traités :" -ForegroundColor Yellow
    $CreatedUsers | Format-Table -AutoSize
} else {
    Write-ErrorMsg "Aucun utilisateur n'a été traité."
}

Write-Host "`nTerminé." -ForegroundColor Green


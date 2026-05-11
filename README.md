# Script Powershell ASR4

## Objectif

Mettre en place des sscript pour manipuler l'environnement utilisant powershell.
Dans cette environnement on peut trouver windows 11, Windows Server.

## Utilisation de `ListeUser`

Il prend en paramettre le fichier csv puis créer les utilisateurs et leurs assignes à leur OU et groupes leurs appartenants

```powershell
.\ListeUser.ps1 -CsvPath "C:\chemin\vers\users.csv"

```

; Installateur Windows d'AfriStock (Inno Setup 6).
; Ne pas lancer à la main : scripts\installateur-windows.ps1 fournit les valeurs ci-dessous.
;   /DVersionApp=1.0.0  /DVersionFichier=1.0.0.1  /DSource=<dossier Release>  /DSortie=<dossier de sortie>

#ifndef VersionApp
  #error Lancer via scripts\installateur-windows.ps1
#endif
#ifndef IconSource
  #error Icône Windows introuvable
#endif

#define NomApp "AfriStock"
#define ExeApp "afristock.exe"

[Setup]
; Identifiant fixe : les mises à jour remplacent l'installation existante au lieu d'en créer une seconde. Ne jamais le changer.
AppId={{8F3C2A71-5D4E-4B9A-9C61-2E7A0B4D93F5}
AppName={#NomApp}
AppVersion={#VersionApp}
AppVerName={#NomApp} {#VersionApp}
AppPublisher=AfriStock
; À ajouter quand le site existe : AppPublisherURL=https://… et AppSupportURL=https://…
VersionInfoVersion={#VersionFichier}
VersionInfoCompany=AfriStock
VersionInfoDescription=Installation d'AfriStock
VersionInfoProductName={#NomApp}
DefaultDirName={autopf}\{#NomApp}
DefaultGroupName={#NomApp}
DisableProgramGroupPage=yes
; Installation pour l'utilisateur courant sans droits d'administrateur ; l'assistant propose « pour tous les utilisateurs ».
PrivilegesRequired=lowest
PrivilegesRequiredOverridesAllowed=dialog
ArchitecturesAllowed=x64compatible
ArchitecturesInstallIn64BitMode=x64compatible
MinVersion=10.0
OutputDir={#Sortie}
OutputBaseFilename=AfriStock-Setup-{#VersionApp}
SetupIconFile=..\..\windows\runner\resources\app_icon.ico
UninstallDisplayIcon={app}\{#ExeApp}
UninstallDisplayName={#NomApp}
Compression=lzma2/max
SolidCompression=yes
WizardStyle=modern
; Fermer AfriStock s'il tourne pendant une mise à jour.
CloseApplications=yes
RestartApplications=no

[Languages]
Name: "fr"; MessagesFile: "compiler:Languages\French.isl"
Name: "en"; MessagesFile: "compiler:Default.isl"

[Tasks]
Name: "bureau"; Description: "{cm:CreateDesktopIcon}"; GroupDescription: "{cm:AdditionalIcons}"

[Files]
Source: "{#Source}\*"; DestDir: "{app}"; Flags: ignoreversion recursesubdirs createallsubdirs
Source: "{#IconSource}"; DestDir: "{app}"; DestName: "AfriStock-{#VersionApp}.ico"; Flags: ignoreversion

[Icons]
Name: "{autoprograms}\{#NomApp}"; Filename: "{app}\{#ExeApp}"; IconFilename: "{app}\AfriStock-{#VersionApp}.ico"
Name: "{autodesktop}\{#NomApp}"; Filename: "{app}\{#ExeApp}"; IconFilename: "{app}\AfriStock-{#VersionApp}.ico"; Tasks: bureau

[Run]
Filename: "{app}\{#ExeApp}"; Description: "{cm:LaunchProgram,{#NomApp}}"; Flags: nowait postinstall skipifsilent

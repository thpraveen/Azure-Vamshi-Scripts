Import-Module SqlServer

 

$SourceServer = "XXXXXX"

$TargetServer = "XXXXXX"

$CatalogName  = "SSISDB"

$FolderName   = "_Config"

 

# 1. Connect to Source and Target SSISDB Catalogs

$SourceConnStr = "Data Source=$SourceServer;Initial Catalog=$CatalogName;Integrated Security=True;"

$TargetConnStr = "Data Source=$TargetServer;Initial Catalog=$CatalogName;Integrated Security=True;"

 

$SourceStore = New-Object Microsoft.SqlServer.Management.IntegrationServices.IntegrationServices ($SourceConnStr)

$TargetStore = New-Object Microsoft.SqlServer.Management.IntegrationServices.IntegrationServices ($TargetConnStr)

 

$SourceFolder = $SourceStore.Catalogs[$CatalogName].Folders[$FolderName]

$TargetCatalog = $TargetStore.Catalogs[$CatalogName]

 

# 2. Recreate the '_Config' Folder on Target if missing

$TargetFolder = $TargetCatalog.Folders[$FolderName]

if (-not $TargetFolder) {

    Write-Host "Creating Folder: $FolderName on $TargetServer..."

    $TargetFolder = New-Object Microsoft.SqlServer.Management.IntegrationServices.Folder ($TargetCatalog, $FolderName, $SourceFolder.Description)

    $TargetFolder.Create()

}

 

# 3. Copy Environments and Variables

foreach ($SrcEnv in $SourceFolder.Environments) {

    $TgtEnv = $TargetFolder.Environments[$SrcEnv.Name]

    if (-not $TgtEnv) {

        Write-Host "Creating Environment: $($SrcEnv.Name)..."

        $TgtEnv = New-Object Microsoft.SqlServer.Management.IntegrationServices.EnvironmentInfo ($TargetFolder, $SrcEnv.Name, $SrcEnv.Description)

        $TgtEnv.Create()

    }

   

    # Copy across each variable inside the environment

    foreach ($SrcVar in $SrcEnv.Variables) {

        if (-not $TgtEnv.Variables[$SrcVar.Name]) {

            Write-Host "  -> Adding Variable: $($SrcVar.Name)"

            # Note: Sensitive values (passwords) cannot be read in plaintext and will need manual entry later

            $VarValue = if ($SrcVar.Sensitive) { $null } else { $SrcVar.Value }

            $TgtEnv.AddVariable($SrcVar.Name, $SrcVar.Type, $VarValue, $SrcVar.Sensitive, $SrcVar.Description)

        }

    }

    $TgtEnv.Alter()

}

 

# 4. Copy Projects

foreach ($SrcProj in $SourceFolder.Projects) {

    Write-Host "Deploying Project: $($SrcProj.Name)..."

    $Stream = New-Object System.IO.MemoryStream

    $SrcProj.GetProjectBytes($Stream)

    $ProjectBytes = $Stream.ToArray()

    $TargetFolder.DeployProject($SrcProj.Name, $ProjectBytes)

}

 

Write-Host "Migration of $FolderName complete!" -ForegroundColor Green


 